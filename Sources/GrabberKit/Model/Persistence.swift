import Foundation

public struct PersistedPlaylistGroup: Codable, Sendable, Equatable {
    public var id: UUID
    public var title: String
    public var sourceURL: String
    public var isCollapsed: Bool

    public init(id: UUID, title: String, sourceURL: String, isCollapsed: Bool) {
        self.id = id
        self.title = title
        self.sourceURL = sourceURL
        self.isCollapsed = isCollapsed
    }
}

public protocol QueuePersisting: Sendable {
    func saveQueue(_ jobs: [PersistedJob])
    func saveHistory(_ jobs: [PersistedJob])
    func saveColumns(_ config: ColumnConfig)
    func savePlaylistGroups(_ groups: [PersistedPlaylistGroup])
    func flushNow() async -> [String]
    func disableWrites()
    func loadQueue() -> [PersistedJob]
    func loadHistory() -> [PersistedJob]
    func loadPlaylistGroups() -> [PersistedPlaylistGroup]
}

public final class Persistence: QueuePersisting {
    static let schemaVersion = 1
    static let historyCap = 200
    static let debounce: TimeInterval = 0.5
    static let retryDelay: TimeInterval = 30

    private enum Store: CaseIterable {
        case queue
        case history
        case columns
    }

    private struct Latest {
        var queue: [PersistedJob]?
        var history: [PersistedJob]?
        var columns: ColumnConfig?
        var groups: [PersistedPlaylistGroup]?
        var unsaved: Set<Store> = []
    }

    private let dir: URL
    private let log: LogWriter
    private let clock: any Clock
    private let latest = Locked(Latest())
    private let writesDisabled = Locked(false)
    private let writer: Writer
    private let saveFailed = Locked<(@Sendable (String) -> Void)?>(nil)
    private let loadFailed = Locked<(@Sendable (QueueLoadNotice) -> Void)?>(nil)
    private let loadFailureReported = Locked(false)
    private let queueFileProtected = Locked(false)

    public func reportSaveFailure(_ handler: @escaping @Sendable (String) -> Void) {
        saveFailed.mutate { $0 = handler }
    }

    public func reportLoadFailure(_ handler: @escaping @Sendable (QueueLoadNotice) -> Void) {
        loadFailed.mutate { $0 = handler }
    }

    public init(
        dir: URL,
        clock: any Clock = SystemClock(),
        log: LogWriter
    ) {
        self.dir = dir
        self.log = log
        self.clock = clock
        writer = Writer(dir: dir, log: log, saveFailed: saveFailed)
    }

    var didFirstWriteFail: Bool {
        get async { await !writer.failures.isEmpty }
    }

    // MARK: - Saves (synchronous stash + debounced write)

    public func disableWrites() {
        writesDisabled.mutate { $0 = true }
        debounceTask.read { $0 }?.cancel()
        latest.mutate { $0.unsaved = [] }
    }

    public func saveQueue(_ jobs: [PersistedJob]) {
        stash(.queue) { $0.queue = jobs }
    }

    public func saveHistory(_ jobs: [PersistedJob]) {
        stash(.history) { $0.history = Self.cappedHistory(jobs) }
    }

    public func saveColumns(_ config: ColumnConfig) {
        stash(.columns) { $0.columns = config }
    }

    public func savePlaylistGroups(_ groups: [PersistedPlaylistGroup]) {
        stash(.queue) { $0.groups = groups }
    }

    public func flushNow() async -> [String] {
        debounceTask.read { $0 }?.cancel()
        await writePending()
        return await writer.failures.sorted { $0.key < $1.key }.map(\.value)
    }

    private let debounceTask = Locked<Task<Void, Never>?>(nil)

    private func stash(_ store: Store, _ change: (inout Latest) -> Void) {
        guard !writesDisabled.read({ $0 }) else { return }
        latest.mutate { state in
            change(&state)
            state.unsaved.insert(store)
        }
        armDebounce(after: Self.debounce)
    }

    private func armDebounce(after delay: TimeInterval) {
        debounceTask.read { $0 }?.cancel()
        let deadline = clock.now.addingTimeInterval(delay)
        let clock = clock
        let task = Task { [weak self] in
            await clock.sleep(until: deadline)
            guard !Task.isCancelled else { return }
            await self?.writePending()
        }
        debounceTask.mutate { $0 = task }
    }

    private let inFlight = Locked<Task<Void, Never>?>(nil)

    // Writes run one after another, so a flush cannot return ahead of one already under way.
    private func writePending() async {
        let task = inFlight.mutate { current in
            let previous = current
            let next = Task {
                await previous?.value
                await self.writeUnsaved()
            }
            current = next
            return next
        }
        await task.value
    }

    private func writeUnsaved() async {
        guard !writesDisabled.read({ $0 }) else { return }
        let stores = latest.mutate { state in
            defer { state.unsaved = [] }
            return state.unsaved
        }
        var failed: Set<Store> = []
        for store in Store.allCases where stores.contains(store) {
            if await !write(store) {
                failed.insert(store)
            }
        }
        guard !failed.isEmpty, !writesDisabled.read({ $0 }) else { return }
        let newerPending = latest.mutate { state in
            let pending = !state.unsaved.isEmpty
            state.unsaved.formUnion(failed)
            return pending
        }
        // A newer change already has its own write coming, which takes these with it.
        if !newerPending {
            armDebounce(after: Self.retryDelay)
        }
    }

    private func write(_ store: Store) async -> Bool {
        switch store {
        case .queue:
            return await writeQueueFile()
        case .history:
            guard let jobs = latest.read({ $0.history }) else { return true }
            let file = HistoryFile(schemaVersion: Self.schemaVersion, jobs: jobs)
            return await writer.write(file, to: "history.json")
        case .columns:
            guard let config = latest.read({ $0.columns }) else { return true }
            let file = ColumnsFile(schemaVersion: Self.schemaVersion, config: config)
            return await writer.write(file, to: "columns.json")
        }
    }

    private func writeQueueFile() async -> Bool {
        fillQueueCacheIfCold()
        guard !queueFileProtected.read({ $0 }) else { return true }
        let state = latest.read { $0 }
        let file = QueueFile(
            schemaVersion: Self.schemaVersion,
            jobs: state.queue ?? [],
            groups: state.groups ?? []
        )
        return await writer.write(file, to: "queue.json")
    }

    // MARK: - Loads (direct, stateless)

    public func loadQueue() -> [PersistedJob] {
        guard let file = loadQueueFile() else { return [] }
        cacheQueueFile(file)
        emit(.persistenceLoaded(file: "queue.json", count: file.jobs.count))
        return file.jobs
    }

    public func loadHistory() -> [PersistedJob] {
        loadJobs(name: "history.json", HistoryFile.self)
    }

    public func loadColumns() -> ColumnConfig? {
        let url = dir.appendingPathComponent("columns.json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        guard let file = try? JSONDecoder().decode(ColumnsFile.self, from: data) else {
            emit(.persistenceCorrupt(file: "columns.json"))
            return nil
        }
        if file.schemaVersion > Self.schemaVersion {
            emit(.persistenceSchemaAhead(file: "columns.json"))
            return nil
        }
        emit(.persistenceLoaded(file: "columns.json", count: file.config.visibleColumns.count))
        return file.config
    }

    public func loadPlaylistGroups() -> [PersistedPlaylistGroup] {
        guard let file = loadQueueFile() else { return [] }
        cacheQueueFile(file)
        emit(.persistenceLoaded(file: "queue.json", count: file.groups.count))
        return file.groups
    }

    private func loadQueueFile() -> QueueFile? {
        let url = dir.appendingPathComponent("queue.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        guard let data = try? Data(contentsOf: url) else {
            setAside(url, cause: .unopenable)
            emit(.persistenceCorrupt(file: "queue.json"))
            return nil
        }
        guard let file = try? JSONDecoder().decode(QueueFile.self, from: data) else {
            setAside(url, cause: .damaged)
            emit(.persistenceCorrupt(file: "queue.json"))
            return nil
        }
        if file.schemaVersion > Self.schemaVersion {
            setAside(url, cause: .newerVersion)
            emit(.persistenceSchemaAhead(file: "queue.json"))
            return nil
        }
        return file
    }

    private func setAside(_ url: URL, cause: QueueLoadNotice.Cause) {
        let copy = UnreadableFileBackup.preserve(url)
        if copy == nil {
            queueFileProtected.mutate { $0 = true }
        }
        let isFirstReport = loadFailureReported.mutate { reported in
            defer { reported = true }
            return !reported
        }
        guard isFirstReport else { return }
        loadFailed.read { $0 }?(QueueLoadNotice(cause: cause, copied: copy != nil, fileURL: copy ?? url))
    }

    // Jobs and groups share one file, so saving one must not drop the other.
    private func fillQueueCacheIfCold() {
        let cold = latest.read { $0.queue == nil || $0.groups == nil }
        guard cold, let file = loadQueueFile() else { return }
        cacheQueueFile(file)
    }

    private func cacheQueueFile(_ file: QueueFile) {
        latest.mutate { state in
            state.queue = state.queue ?? file.jobs
            state.groups = state.groups ?? file.groups
        }
    }

    private func loadJobs<F: SchemaVersioned>(name: String, _: F.Type) -> [PersistedJob] {
        let url = dir.appendingPathComponent(name)
        guard let data = try? Data(contentsOf: url) else { return [] }
        guard let file = try? JSONDecoder().decode(F.self, from: data) else {
            emit(.persistenceCorrupt(file: name))
            return []
        }
        if file.schemaVersion > Self.schemaVersion {
            emit(.persistenceSchemaAhead(file: name))
            return []
        }
        emit(.persistenceLoaded(file: name, count: file.jobs.count))
        return file.jobs
    }

    private func emit(_ event: LogEvent) {
        Task { await log.log(event) }
    }

    static func cappedHistory(_ jobs: [PersistedJob]) -> [PersistedJob] {
        Array(
            jobs
                .sorted { ($0.finishedAt ?? .distantPast) > ($1.finishedAt ?? .distantPast) }
                .prefix(historyCap)
        )
    }
}

protocol SchemaVersioned: Decodable {
    var schemaVersion: Int { get }
    var jobs: [PersistedJob] { get }
}

extension QueueFile: SchemaVersioned {}
extension HistoryFile: SchemaVersioned {}

// MARK: - The actor that owns file IO and the per-file failures

extension Persistence {
    actor Writer {
        private let dir: URL
        private let log: LogWriter
        private let saveFailed: Locked<(@Sendable (String) -> Void)?>
        private var lastWritten: [String: Data] = [:]
        private(set) var failures: [String: String] = [:]

        init(dir: URL, log: LogWriter, saveFailed: Locked<(@Sendable (String) -> Void)?>) {
            self.dir = dir
            self.log = log
            self.saveFailed = saveFailed
        }

        func write(_ value: some Encodable, to name: String) async -> Bool {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            do {
                let data = try encoder.encode(value)
                if data != lastWritten[name] || failures[name] != nil {
                    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                    try data.write(to: dir.appendingPathComponent(name), options: .atomic)
                    lastWritten[name] = data
                }
            } catch {
                let isNew = failures[name] == nil
                let sentence = SaveFailureNotice.sentence(file: name, error: error)
                failures[name] = sentence
                await log.log(.persistenceWriteFailed(file: name, error: "\(error)"))
                if isNew {
                    saveFailed.read { $0 }?(sentence)
                }
                return false
            }
            if failures.removeValue(forKey: name) != nil {
                await log.log(.persistenceRecovered(file: name))
            }
            return true
        }
    }
}
