import Foundation

public protocol DownloadEngineProtocol: Sendable {
    var events: AsyncStream<QueueEvent> { get }
    func currentSnapshot() async -> QueueSnapshot
    func hasActiveJobs() async -> Bool

    func submit(
        _ request: DownloadRequest,
        force: Bool,
        prefetchedMetadata: MediaMetadata?
    ) async -> SubmitResult
    func restore(active: [PersistedJob], history: [PersistedJob]) async
    func revalidate() async

    func pause(_ id: UUID) async
    func resume(_ id: UUID) async
    func retry(_ id: UUID) async
    func retryWithCookies(_ id: UUID) async
    func setPasscode(_ passcode: String, for url: String) async
    func retryWithPasscode(_ id: UUID, passcode: String) async
    func cancel(_ id: UUID) async
    func remove(_ id: UUID) async
    func resolveNameClash(_ id: UUID, _ choice: NameChoice) async
    func forceStart(_ id: UUID) async
    func willForceStartEvict(_ id: UUID) async -> Bool
    func resetCircuit(_ host: RateHost) async
    func resetAllCircuits() async
    /// Starts whatever a changed parallel-download limit now allows; running downloads carry on.
    func applyConcurrencyLimit() async
    /// Applies the network path as it is now and returns whether it is online.
    func recheckNetwork() async -> Bool

    func upsertPlaylistGroup(_ group: PersistedPlaylistGroup) async
    func setPlaylistGroupCollapsed(id: UUID, _ collapsed: Bool) async
    func loadPlaylistGroupsFromPersistence() async

    func preview(_ url: String, onWait: (@Sendable (Date?) -> Void)?) async -> Result<MediaMetadata, MetadataError>
    func previewPlaylist(_ url: String, onWait: (@Sendable (Date?) -> Void)?) async
        -> Result<PlaylistDump, MetadataError>
    func submitPlaylistItems(_ items: [PlaylistSubmitItem]) async -> [UUID]
    func ensureShield() async
    func restartShield() async -> Bool
    func diagnostics() async -> EngineDiagnostics

    func shutdown() async
}

public struct EngineDebugFlags: Sendable {
    public var concurrencyCapOverride: Int?

    public init(concurrencyCapOverride: Int? = nil) {
        self.concurrencyCapOverride = concurrencyCapOverride
    }
}

public struct EngineDependencies: Sendable {
    public var runner: ProcessRunning
    public var fileManager: FileManaging
    public var probe: MetadataProbing
    public var envProbe: EnvironmentProbing
    public var clock: any Clock
    public var ytDlp: YtDlpLocator
    public var ytDlpVersion: String

    public var ytDlpURL: URL {
        ytDlp.url
    }

    public var jobLogDir: URL
    public var cookieBrowsers: BrowserLocations
    // Where working folders and their registry live.
    public var locations: AppLocations
    public var ytDlpIsExecutable: @Sendable (URL) -> Bool
    public var debugFlags: EngineDebugFlags
    public var tuning: EngineTuning
    public var ffmpegURL: URL?
    public var ffprobeURL: URL?
    // Injected so a test can drive the integrity path without a real ffprobe on disk.
    public var ffprobeIsExecutable: @Sendable (URL) -> Bool
    public var log: LogWriter?
    public var persistence: any QueuePersisting
    // Called on remove(_:) to delete the job's raw log; defaults to JobLog.delete.
    public var deleteJobLog: (@Sendable (UUID) -> Void)?
    public var networkMonitor: any NetworkPathMonitoring
    public var potProvider: any PotProviding
    public var playerClientOrder: any PlayerClientOrdering
    public var nodeURL: URL?
    // Injected so a test never fills the user's Trash.
    public var trash: @Sendable (URL) throws -> Void

    public init(
        runner: ProcessRunning,
        fileManager: FileManaging = FoundationFileManager(),
        probe: MetadataProbing,
        envProbe: EnvironmentProbing,
        clock: any Clock = SystemClock(),
        ytDlp: YtDlpLocator,
        ytDlpVersion: String = "unknown",
        jobLogDir: URL,
        cookieBrowsers: BrowserLocations,
        locations: AppLocations,
        ytDlpIsExecutable: @escaping @Sendable (URL) -> Bool = { _ in true },
        debugFlags: EngineDebugFlags = .init(),
        tuning: EngineTuning = .default,
        ffmpegURL: URL? = nil,
        ffprobeURL: URL? = nil,
        ffprobeIsExecutable: @escaping @Sendable (URL) -> Bool = { url in
            FileManager.default.isExecutableFile(atPath: url.path)
        },
        log: LogWriter? = nil,
        persistence: any QueuePersisting = NoopPersisting(),
        deleteJobLog: (@Sendable (UUID) -> Void)? = nil,
        networkMonitor: (any NetworkPathMonitoring)? = nil,
        potProvider: any PotProviding = MissingPotProvider(),
        playerClientOrder: any PlayerClientOrdering = BundledPlayerClientOrder(),
        nodeURL: URL? = nil,
        trash: @escaping @Sendable (URL) throws -> Void = { url in
            try FileManager.default.trashItem(at: url, resultingItemURL: nil)
        }
    ) {
        self.trash = trash
        self.runner = runner
        self.fileManager = fileManager
        self.probe = probe
        self.envProbe = envProbe
        self.clock = clock
        self.ytDlp = ytDlp
        self.ytDlpVersion = ytDlpVersion
        self.jobLogDir = jobLogDir
        self.cookieBrowsers = cookieBrowsers
        self.locations = locations
        self.ytDlpIsExecutable = ytDlpIsExecutable
        self.debugFlags = debugFlags
        self.tuning = tuning
        self.ffmpegURL = ffmpegURL
        self.ffprobeURL = ffprobeURL
        self.ffprobeIsExecutable = ffprobeIsExecutable
        self.log = log
        self.persistence = persistence
        if let deleteJobLog {
            self.deleteJobLog = deleteJobLog
        } else {
            self.deleteJobLog = { id in JobLog.delete(id: id, dir: jobLogDir) }
        }
        self.networkMonitor = networkMonitor ?? AlwaysOnlineMonitor()
        self.potProvider = potProvider
        self.playerClientOrder = playerClientOrder
        self.nodeURL = nodeURL
    }

    public static func live(
        ytDlp: YtDlpLocator,
        ffprobeURL: URL? = nil,
        debugFlags: EngineDebugFlags = .init(),
        log: LogWriter? = nil,
        persistence: (any QueuePersisting)? = nil,
        locations: AppLocations
    ) -> EngineDependencies {
        let runner = ProcessRunner()
        let tuning = EngineTuning.resolved()
        let bucket = MetadataTokenBucket(
            limit: tuning.metadataProbeLimit,
            windowSeconds: tuning.metadataProbeWindowSeconds,
            clock: SystemClock()
        )
        let potProvider = PotProviderProcess(
            installer: PotPluginInstaller.live(locations: locations, log: log),
            runner: runner,
            pinger: URLSessionShieldPinger(),
            tuning: tuning,
            log: log,
            portChecker: LoopbackPortChecker()
        )
        return EngineDependencies(
            runner: runner,
            probe: MetadataProbe(ytDlp: ytDlp, runner: runner, bucket: bucket, log: log),
            envProbe: EnvironmentProbe(tools: .live()),
            clock: SystemClock(),
            ytDlp: ytDlp,
            jobLogDir: locations.jobLogs,
            cookieBrowsers: locations.browsers,
            locations: locations,
            ytDlpIsExecutable: { FileManager.default.isExecutableFile(atPath: $0.path) },
            debugFlags: debugFlags,
            tuning: tuning,
            // Passed even when missing, so yt-dlp reports it instead of using whatever is on the PATH.
            ffmpegURL: ManagedTools.live().ffmpegURL,
            ffprobeURL: ffprobeURL ?? Self.locateFfprobe(),
            log: log,
            persistence: persistence ?? NoopPersisting(),
            networkMonitor: NWPathNetworkMonitor(
                offlineGrace: TimeInterval(tuning.networkOfflineGraceSeconds),
                onlineSettle: TimeInterval(tuning.networkOnlineSettleSeconds)
            ),
            potProvider: potProvider,
            playerClientOrder: LivePlayerClientOrder(directory: locations.playerClients, log: log),
            nodeURL: Self.locateNode()
        )
    }

    private static func locateNode() -> URL? {
        let url = ManagedTools.live().nodeURL
        return FileManager.default.isExecutableFile(atPath: url.path) ? url : nil
    }

    private static func locateFfprobe() -> URL? {
        let url = ManagedTools.live().ffprobeURL
        return FileManager.default.isExecutableFile(atPath: url.path) ? url : nil
    }
}

public struct NoopPersisting: QueuePersisting {
    public init() {}
    public func saveQueue(_: [PersistedJob]) {}
    public func saveHistory(_: [PersistedJob]) {}
    public func saveColumns(_: ColumnConfig) {}
    public func savePlaylistGroups(_: [PersistedPlaylistGroup]) {}
    public func flushNow() async -> [String] {
        []
    }

    public func disableWrites() {}
    public var didLoadCleanly: Bool {
        true
    }

    public func loadQueue() -> [PersistedJob] {
        []
    }

    public func loadHistory() -> [PersistedJob] {
        []
    }

    public func loadPlaylistGroups() -> [PersistedPlaylistGroup] {
        []
    }
}

public extension DownloadEngineProtocol {
    func preview(_ url: String) async -> Result<MediaMetadata, MetadataError> {
        await preview(url, onWait: nil)
    }

    func previewPlaylist(_ url: String) async -> Result<PlaylistDump, MetadataError> {
        await previewPlaylist(url, onWait: nil)
    }
}
