import Foundation

public actor DownloadEngine: DownloadEngineProtocol {
    let dependencies: EngineDependencies
    let preferences: Preferences

    var jobs: [DownloadJob] = []
    var revision: UInt64 = 0
    var queueHalts: Set<QueueHaltReason> = []
    var deferrals: [(id: UUID, notBefore: Date)] = []
    var hostWakeIDs: [RateHost: UUID] = [:]
    var deferralTask: Task<Void, Never>?
    var publishedFiles: [UUID: [UUID: URL]] = [:]
    var sweepTask: Task<Void, Never>?
    var probeInFlight = false
    var capOverrideForTests: Int?

    var rateLimiter: RateLimiter
    var isOnline = true
    var networkTask: Task<Void, Never>?
    var shieldStatus: ShieldStatus = .missing
    var lastProbeClient: String?
    var shieldTask: Task<Void, Never>?
    var loggedStates: [UUID: String] = [:]
    var pendingProgress: [UUID: Progress] = [:]
    var progressPublishedAt = Date.distantPast
    var progressTask: Task<Void, Never>?
    // Passcodes typed for a link before its job exists; a submitted job takes its link's entry for itself.
    var passcodes: [String: String] = [:]
    var ytDlpVersionCache: (url: URL, version: String)?
    var playlistGroupRegistry: [UUID: PersistedPlaylistGroup] = [:]

    let eventContinuation: AsyncStream<QueueEvent>.Continuation

    public nonisolated let events: AsyncStream<QueueEvent>

    public init(dependencies: EngineDependencies, preferences: Preferences) {
        self.dependencies = dependencies
        self.preferences = preferences
        let (stream, continuation) = AsyncStream<QueueEvent>.makeStream()
        eventContinuation = continuation
        events = stream
        let seedCap = dependencies.debugFlags.concurrencyCapOverride ?? preferences.maxConcurrentDownloads
        rateLimiter = RateLimiter(tuning: dependencies.tuning, preferencesCap: seedCap)
        let monitor = dependencies.networkMonitor
        Task { [weak self] in
            await self?.startNetworkMonitoring(monitor)
        }
        let shieldChanges = dependencies.potProvider.statusChanges
        Task { [weak self] in
            await self?.startShieldMonitoring(shieldChanges)
        }
    }

    // MARK: - Queries

    public func currentSnapshot() -> QueueSnapshot {
        buildSnapshot()
    }

    public func hasActiveJobs() -> Bool {
        jobs.contains { isActive($0.state) }
    }

    private func isActive(_ state: JobState) -> Bool {
        switch state {
        case .probing, .running, .waitingForNetwork, .cooldown: true
        default: false
        }
    }

    // MARK: - Intents

    public func submit(
        _ request: DownloadRequest,
        force: Bool,
        prefetchedMetadata: MediaMetadata?
    ) async -> SubmitResult {
        if !force, let existing = jobs.first(where: { $0.request == request }) {
            return .duplicateExists(
                existing: existing.id,
                wasCompleted: existing.state == .completed
            )
        }
        let job = DownloadJob(request: request)
        job.videoPassword = passcodes.removeValue(forKey: request.url)
        if let meta = prefetchedMetadata {
            job.title = meta.title
            job.thumbnailURL = meta.thumbnailURL
            job.extractor = meta.extractor
            job.durationSeconds = meta.durationSeconds
            job.prepared = meta.prepared
        }
        jobs.append(job)
        let position = queuedCount()
        bump()
        emitSnapshot()
        logEvent(.jobEnqueued(id: job.id, url: request.url, queuePosition: position))
        evaluateSchedule()
        return .queued(job.id)
    }

    public func submitPlaylistItems(_ items: [PlaylistSubmitItem]) async -> [UUID] {
        let queuePositionBase = queuedCount()
        var enqueued: [DownloadJob] = []
        for item in items {
            guard let job = makeJob(from: item) else { continue }
            jobs.append(job)
            enqueued.append(job)
        }
        guard !enqueued.isEmpty else { return [] }

        bump()
        emitSnapshot()
        if let groupID = enqueued.first?.playlistGroupID {
            logEvent(.playlistEnqueued(groupID: groupID, count: enqueued.count))
        }
        for (offset, job) in enqueued.enumerated() {
            logEvent(.jobEnqueued(
                id: job.id,
                url: job.request.url,
                queuePosition: queuePositionBase + offset + 1
            ))
        }
        evaluateSchedule()
        return enqueued.map(\.id)
    }

    private func makeJob(from item: PlaylistSubmitItem) -> DownloadJob? {
        if !item.force, jobs.contains(where: { $0.request == item.request }) {
            return nil
        }
        let job = DownloadJob(request: item.request)
        if let meta = item.prefetched {
            job.title = meta.title
            job.thumbnailURL = meta.thumbnailURL
            job.extractor = meta.extractor
            job.durationSeconds = meta.durationSeconds
        }
        job.playlistGroupID = item.playlistGroupID
        job.playlistIndex = item.playlistIndex
        job.presetChoice = item.nameChoice
        return job
    }

    private(set) var producedJobsOnRestore = false

    public func restore(active: [PersistedJob], history: [PersistedJob]) async {
        // A crash between the two writes can leave a finished job in both; history is the newer.
        let finished = Set(history.map(\.id))
        jobs = (active.filter { !finished.contains($0.id) } + history).map(Self.downloadJob(from:))
        jobs.forEach(rememberPublished)
        repairWorkFolderList()
        // Before anything is scheduled, so a published file is never downloaded again.
        let recovered = recoverInterruptedPublishes()
        producedJobsOnRestore = publishRestoredJobs()
        for id in recovered {
            Task { await removeWorkFolderOnceSaved(id) }
        }
        sweepWorkFolders()
        sweepDaily()
    }

    public func revalidate() async {
        let report = await dependencies.envProbe.probe()
        guard report.isReadyForDownloads else { return }
        queueHalts.remove(.depMissing)
        bump()
        emitSnapshot()
        evaluateSchedule()
    }

    public func pause(_ id: UUID) async {
        guard let job = jobs.first(where: { $0.id == id }), job.state == .running, !job.isFinishing else { return }
        job.state = .paused
        bump()
        emitSnapshot()
        logEvent(.jobPaused(id: id))
        childTasks[id]?.cancel()
        evaluateSchedule()
    }

    public func resume(_ id: UUID) async {
        guard let index = pausedJobIndex(id) else { return }
        let job = jobs.remove(at: index)
        cancelDeferral(id)
        job.cooldownUntil = nil
        job.state = .queued
        job.progress = nil
        job.sizeBytes = nil
        jobs.append(job)
        bump()
        emitSnapshot()
        logEvent(.jobResumed(id: id))
        evaluateSchedule()
    }

    public func cancel(_ id: UUID) async {
        guard let job = jobs.first(where: { $0.id == id }) else { return }
        let run = childTasks[id]
        switch job.state {
        case .running:
            cancelChild(id)
        case .probing:
            probeTask?.cancel()
            markCancelled(id)
        case .queued, .paused, .cooldown, .waitingForNetwork:
            cancelDeferral(id)
            markCancelled(id)
        // A waiting job holds a whole download, which only Skip or Remove discards.
        case .awaitingNameChoice, .completed, .cancelled, .failed:
            return
        }
        removeWorkFolder(id, after: run)
    }

    public func remove(_ id: UUID) async {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return }
        let job = jobs[index]
        let wasRunning = job.state == .running || job.state == .probing
        if job.state == .running {
            childTasks[id]?.cancel()
        } else if job.state == .probing {
            probeTask?.cancel()
        }
        dependencies.deleteJobLog?(id)
        removeWorkFolder(id, after: childTasks[id])
        jobs.remove(at: index)
        childTasks[id] = nil
        bump()
        emitSnapshot()
        logEvent(.jobRemoved(id: id, wasRunning: wasRunning))
        evaluateSchedule()
    }

    public func shutdown() async {
        isShuttingDown = true
        for job in jobs where job.state == .running || job.state == .probing {
            childTasks[job.id]?.cancel()
        }
        probeTask?.cancel()
        deferralTask?.cancel()
        deferralTask = nil
        sweepTask?.cancel()
        networkTask?.cancel()
        networkTask = nil
        shieldTask?.cancel()
        shieldTask = nil
        for (_, task) in childTasks {
            await task.value
        }
        if let probeTask {
            await probeTask.value
        }
        await dependencies.potProvider.stop()
        shieldStatus = await dependencies.potProvider.status
    }

    // MARK: - Detached work handles

    var childTasks: [UUID: Task<Void, Never>] = [:]
    var isShuttingDown = false
    var probeTask: Task<Void, Never>?

    private func cancelChild(_ id: UUID) {
        childTasks[id]?.cancel()
    }

    private func pausedJobIndex(_ id: UUID) -> Int? {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return nil }
        return jobs[index].state == .paused ? index : nil
    }

    func bump() {
        revision += 1
    }
}

// MARK: - Scheduling

extension DownloadEngine {
    func evaluateSchedule() {
        guard !isShuttingDown else { return }
        defer { ensureHostCooldownWakes() }
        guard queueHalts.isEmpty else { return }
        rateLimiter.setPreferencesCap(cap)
        let now = dependencies.clock.now
        let rateBlocked = blockedHostIDs(now: now, queuedOnly: true)
        let hostCapBlocked = hostCapBlockedIDs(
            running: jobs.filter { $0.state == .running },
            deferredIDs: Set(deferrals.map(\.id))
        )
        let input = SchedulerInput(
            queued: snapshotsForState { $0 == .queued },
            running: snapshotsForState { $0 == .running },
            cap: effectiveCap,
            deferredIDs: Set(deferrals.map(\.id)),
            blockedHostIDs: rateBlocked.union(hostCapBlocked),
            blockedProbeHostIDs: blockedHostIDs(now: now, queuedOnly: false),
            probeIdle: !probeInFlight
        )
        for id in Scheduler.nextDownloads(input) {
            markRunning(id)
            launchDownload(id: id)
        }
        if !probeInFlight, let probeID = Scheduler.nextProbe(input) {
            probeInFlight = true
            markProbing(probeID)
            launchProbe(id: probeID)
        }
    }

    private func snapshotsForState(_ match: (JobState) -> Bool) -> [JobSnapshot] {
        jobs.filter { match($0.state) }.map { $0.snapshot(availableActions: []) }
    }
}
