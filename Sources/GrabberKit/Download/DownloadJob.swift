import Foundation

// @unchecked: only the engine's actor touches it, and CI's toolchain flags guard-bound reuse as a race.
final class DownloadJob: @unchecked Sendable {
    let id: UUID
    var request: DownloadRequest
    var title: String?
    var thumbnailURL: String?
    var extractor: String?
    var durationSeconds: Int?
    var state: JobState
    var progress: Progress?
    // Set in the re-queue paths when a host cooldown defers this job.
    var cooldownUntil: Date?
    var sizeBytes: Int64?
    var attempt: Int
    var outputFiles: [URL]
    // Not persisted: a relaunch does not re-judge a finished file.
    var integrityVerdict: IntegrityVerdict?
    var actualQuality: String?
    var receipt: Receipt?
    // The taken name while a question about it is open.
    var nameClash: String?
    // Memory only, so a quit asks again.
    var pendingChoice: PendingChoice?
    // Memory only. Chosen at submit, before the taken name is known.
    var presetChoice: NameChoice?
    let addedAt: Date
    var finishedAt: Date?
    // Force-start evicts the oldest-startedAt running job.
    var startedAt: Date?
    var playerClientUsed: String?
    // Memory only. A bot-check burns the client this job already tried.
    var burnedPlayerClients: Set<String> = []
    var playlistGroupID: UUID?
    var playlistIndex: Int?
    var probeWaitUntil: Date?
    // Memory only, never persisted; cleared when this job reaches a final state.
    var videoPassword: String?
    // Memory only, so a log that cannot be written is reported once per job.
    var reportedLogFailure = false
    // Memory only. Identifies the current download run so stale exits are ignored.
    var runID: UUID?
    // Memory only. Set once post-processing starts, when stopping would throw the download away.
    var isFinishing = false
    // Memory only. The first download launch takes it, so a retry always starts from the link.
    var prepared: PreparedInfo?

    init(request: DownloadRequest, id: UUID = UUID(), addedAt: Date = .now) {
        self.id = id
        self.request = request
        self.addedAt = addedAt
        title = nil
        extractor = nil
        durationSeconds = nil
        state = .queued
        progress = nil
        cooldownUntil = nil
        sizeBytes = nil
        attempt = 0
        outputFiles = []
        integrityVerdict = nil
        actualQuality = nil
        finishedAt = nil
        startedAt = nil
        playerClientUsed = nil
        playlistGroupID = nil
        playlistIndex = nil
        probeWaitUntil = nil
    }

    func snapshot(availableActions: Set<RowAction>, signInAdvice: SignInAdvice = .none) -> JobSnapshot {
        JobSnapshot(
            id: id,
            url: request.url,
            rateHost: RateHost(urlString: request.url),
            title: title,
            thumbnailURL: thumbnailURL,
            state: state,
            progress: progress,
            kind: request.kind,
            durationSeconds: durationSeconds,
            extractor: extractor,
            addedAt: addedAt,
            finishedAt: finishedAt,
            destFolder: request.destFolder,
            outputFiles: outputFiles,
            sizeBytes: sizeBytes,
            actualQuality: actualQuality,
            attempt: attempt,
            cooldownUntil: cooldownUntil,
            playerClientUsed: playerClientUsed,
            playlistGroupID: playlistGroupID,
            playlistIndex: playlistIndex,
            integrityVerdict: integrityVerdict,
            availableActions: availableActions,
            probeWaitUntil: probeWaitUntil,
            signInAdvice: signInAdvice,
            isFinishing: isFinishing && state == .running,
            nameClash: state == .running || state == .awaitingNameChoice ? nameClash : nil
        )
    }
}
