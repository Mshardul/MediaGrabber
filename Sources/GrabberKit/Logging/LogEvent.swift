import Foundation

public enum LogLevel: String, Sendable {
    case debug
    case info
    case warn
    case error
}

enum LogCategory: String, Sendable {
    case engine
    case scheduler
    case deps
    case ui
    case persistence
}

public enum LogEvent: Sendable {
    case appLaunched
    case toolsResolved(ytDlpVersion: String, ytDlpPath: String)
    case probeCompleted(url: String, title: String?, ok: Bool, reason: String? = nil)
    case probeProcess(argvRedacted: [String], exitCode: Int32, durationMs: Int, stderrExcerpt: String, outcome: String)
    case probeAttempt(url: String, attempt: Int, client: String?, outcome: String, retrying: Bool)
    case jobStateChanged(jobID: UUID, from: String, to: String)
    case processLaunched(jobID: UUID? = nil, executable: String, argvRedacted: [String])
    case processExited(jobID: UUID? = nil, executable: String, code: Int32, durationMs: Int? = nil)
    case jobAttemptFailed(jobID: UUID, errorKey: String, detail: String, client: String?, attempt: Int, retrying: Bool)
    case jobEnqueued(id: UUID, url: String, queuePosition: Int)
    case playlistEnqueued(groupID: UUID, count: Int)
    case jobStartedByScheduler(id: UUID, running: Int, cap: Int)
    case jobPaused(id: UUID)
    case jobResumed(id: UUID)
    case jobRemoved(id: UUID, wasRunning: Bool)
    case jobForceStarted(id: UUID, evicted: UUID?)
    case jobDeferred(id: UUID, until: Date, reason: DeferReason)
    case jobRetried(id: UUID)
    case persistenceLoaded(file: String, count: Int)
    case persistenceCorrupt(file: String)
    case persistenceSchemaAhead(file: String)
    case persistenceWriteFailed(file: String, error: String)
    case persistenceRecovered(file: String)
    case consumerStreamEnded
    case relaunchFailed(error: String)
    case diagnosticsShareFailed(error: String)
    case updateCheckFailed(error: String)
    case licenseTextMissing(id: String)
    case licenseTextUnreadable(id: String, error: String)
    case revealTargetMissing(jobID: UUID)
    case showLogTargetMissing(jobID: UUID)
    case revealFileMissing(file: String)
    case downloadPageOpenFailed
    case webPageOpenFailed
    case fileOpenFailed(jobID: UUID, error: String)
    case lastCheckUnreadable(error: String)
    case jobLogWriteFailed(jobID: UUID, error: String)
    case jobDuplicateSubmitPrompted(existing: UUID)
    case jobDuplicateSubmitConfirmed
    case jobDuplicateSubmitCancelled
    case hostRateStateChanged(host: String, from: String, to: String)
    case circuitOpened(host: String, strikes: Int)
    case circuitReset(host: String, byUser: Bool)
    case adaptiveConcurrencyChanged(host: String, from: Int, to: Int, reason: String)
    case networkPathChanged(online: Bool)
    case hostBlockOverridden(host: String, jobID: UUID)
    case shieldStarted(port: Int)
    case shieldExited(code: Int32)
    case shieldRestarted(reason: String)
    case shieldMissing
    case shieldNoFreePort
    case playerClientFetchFailed(error: String)
    case pluginCopyFailed(error: String)
    case filenameFormatReplaced(format: String)
    case publishFailed(jobID: UUID, error: String)
    case workFolderCleanupFailed(jobID: UUID, error: String)
    case uncheckedRecordFailed(jobID: UUID, error: String)
    case nameChoiceMade(jobID: UUID, choice: String)
    case fileVerified(jobID: UUID, verdict: String)
    case filePublished(jobID: UUID, path: String)
    case workFolderSwept(jobID: UUID, reason: String)
    case workFolderSweepFailed(error: String)
    case workFolderListRebuilt

    var key: String {
        switch self {
        case .appLaunched: "app.launched"
        case .toolsResolved: "app.tools"
        case .probeCompleted: "probe.completed"
        case .probeProcess: "probe.process"
        case .probeAttempt: "probe.attempt"
        case .jobStateChanged: "job.state_changed"
        case .processLaunched: "process.launched"
        case .processExited: "process.exited"
        case .jobAttemptFailed: "job.attempt_failed"
        case .jobEnqueued: "job.enqueued"
        case .playlistEnqueued: "playlist.enqueued"
        case .jobStartedByScheduler: "job.started_by_scheduler"
        case .jobPaused: "job.paused"
        case .jobResumed: "job.resumed"
        case .jobRemoved: "job.removed"
        case .jobForceStarted: "job.force_started"
        case .jobDeferred: "job.deferred"
        case .jobRetried: "job.retried"
        case .persistenceLoaded: "persistence.loaded"
        case .persistenceCorrupt: "persistence.corrupt"
        case .persistenceSchemaAhead: "persistence.schema_ahead"
        case .persistenceWriteFailed: "persistence.write_failed"
        case .persistenceRecovered: "persistence.recovered"
        case .consumerStreamEnded: "consumer.stream_ended"
        case .relaunchFailed: "app.relaunch_failed"
        case .diagnosticsShareFailed: "diagnostics.share_failed"
        case .updateCheckFailed: "app_update.check_failed"
        case .licenseTextMissing: "license.text_missing"
        case .licenseTextUnreadable: "license.text_unreadable"
        case .revealTargetMissing: "reveal.target_missing"
        case .showLogTargetMissing: "show_log.target_missing"
        case .revealFileMissing: "reveal.file_missing"
        case .downloadPageOpenFailed: "download_page.open_failed"
        case .webPageOpenFailed: "web_page.open_failed"
        case .fileOpenFailed: "file.open_failed"
        case .lastCheckUnreadable: "diagnostics.last_check_unreadable"
        case .jobLogWriteFailed: "job.log_write_failed"
        case .jobDuplicateSubmitPrompted: "job.duplicate_submit_prompted"
        case .jobDuplicateSubmitConfirmed: "job.duplicate_submit_confirmed"
        case .jobDuplicateSubmitCancelled: "job.duplicate_submit_cancelled"
        case .hostRateStateChanged: "host.rate_state_changed"
        case .circuitOpened: "circuit.opened"
        case .circuitReset: "circuit.reset"
        case .adaptiveConcurrencyChanged: "scheduler.adaptive_concurrency_changed"
        case .networkPathChanged: "network.path_changed"
        case .hostBlockOverridden: "scheduler.host_block_overridden"
        case .shieldStarted: "shield.started"
        case .shieldExited: "shield.exited"
        case .shieldRestarted: "shield.restarted"
        case .shieldMissing: "shield.missing"
        case .shieldNoFreePort: "shield.no_free_port"
        case .playerClientFetchFailed: "player_clients.fetch_failed"
        case .pluginCopyFailed: "shield.plugin_copy_failed"
        case .filenameFormatReplaced: "filename.format_replaced"
        case .publishFailed: "job.publish_failed"
        case .workFolderCleanupFailed: "job.work_folder_cleanup_failed"
        case .uncheckedRecordFailed: "job.unchecked_record_failed"
        case .nameChoiceMade: "job.name_choice"
        case .fileVerified: "job.file_verified"
        case .filePublished: "job.file_published"
        case .workFolderSwept: "job.work_folder_swept"
        case .workFolderSweepFailed: "job.work_folder_sweep_failed"
        case .workFolderListRebuilt: "job.work_folder_list_rebuilt"
        }
    }

    var category: LogCategory {
        switch self {
        case .appLaunched: .ui
        case .probeCompleted, .probeProcess, .probeAttempt: .engine
        case .jobStateChanged: .engine
        case .processLaunched, .processExited, .jobAttemptFailed: .engine
        case .jobEnqueued, .playlistEnqueued, .jobStartedByScheduler: .scheduler
        case .jobPaused, .jobResumed, .jobRemoved, .jobRetried: .engine
        case .jobForceStarted, .jobDeferred: .scheduler
        case .persistenceLoaded, .persistenceCorrupt, .persistenceSchemaAhead,
             .persistenceWriteFailed, .persistenceRecovered: .persistence
        case .consumerStreamEnded, .relaunchFailed, .diagnosticsShareFailed, .updateCheckFailed,
             .licenseTextMissing, .licenseTextUnreadable: .ui
        case .revealTargetMissing, .showLogTargetMissing, .revealFileMissing, .downloadPageOpenFailed,
             .webPageOpenFailed,
             .fileOpenFailed, .lastCheckUnreadable: .ui
        case .jobLogWriteFailed: .persistence
        case .jobDuplicateSubmitPrompted, .jobDuplicateSubmitConfirmed,
             .jobDuplicateSubmitCancelled: .ui
        case .hostRateStateChanged, .circuitOpened, .circuitReset,
             .adaptiveConcurrencyChanged, .networkPathChanged, .hostBlockOverridden: .scheduler
        case .shieldStarted, .shieldExited, .shieldRestarted, .shieldMissing, .shieldNoFreePort: .deps
        case .playerClientFetchFailed, .pluginCopyFailed, .toolsResolved: .deps
        case .filenameFormatReplaced, .publishFailed, .workFolderCleanupFailed, .uncheckedRecordFailed,
             .nameChoiceMade, .fileVerified, .filePublished, .workFolderSwept, .workFolderSweepFailed,
             .workFolderListRebuilt: .engine
        }
    }

    var jobID: UUID? {
        switch self {
        case let .jobStateChanged(jobID, _, _): jobID
        case let .processLaunched(jobID, _, _): jobID
        case let .processExited(jobID, _, _, _): jobID
        case let .jobAttemptFailed(jobID, _, _, _, _, _): jobID
        case let .jobEnqueued(id, _, _): id
        case let .jobStartedByScheduler(id, _, _): id
        case let .jobPaused(id): id
        case let .jobResumed(id): id
        case let .jobRemoved(id, _): id
        case let .jobForceStarted(id, _): id
        case let .jobDeferred(id, _, _): id
        case let .jobRetried(id): id
        case let .revealTargetMissing(jobID): jobID
        case let .showLogTargetMissing(jobID): jobID
        case let .jobLogWriteFailed(jobID, _): jobID
        case let .publishFailed(jobID, _), let .workFolderCleanupFailed(jobID, _),
             let .uncheckedRecordFailed(jobID, _), let .nameChoiceMade(jobID, _): jobID
        case let .fileVerified(jobID, _), let .filePublished(jobID, _), let .workFolderSwept(jobID, _): jobID
        case let .hostBlockOverridden(_, jobID): jobID
        case .playlistEnqueued: nil
        default: nil
        }
    }
}

// Home-dir paths → ~, proxy creds / cookie / username / password stripped.
enum LogRedaction {
    private static let homePrefix = "/Users/"

    static func redact(_ value: String) -> String {
        redactCookieHeaders(stripCredentials(rewriteHomePaths(value)))
    }

    private static let cookieHeader = try? NSRegularExpression(
        pattern: "\\b((?:set-)?cookie):[^\\n]*",
        options: [.caseInsensitive]
    )

    static func redactCookieHeaders(_ value: String) -> String {
        guard let cookieHeader else { return value }
        let range = NSRange(value.startIndex..., in: value)
        return cookieHeader.stringByReplacingMatches(
            in: value, options: [], range: range, withTemplate: "$1: <redacted>"
        )
    }

    static func redact(_ fields: [String: String]) -> [String: String] {
        var out: [String: String] = [:]
        for (key, value) in fields {
            if isSecretKey(key) {
                out[key] = "<redacted>"
            } else {
                out[key] = redact(value)
            }
        }
        return out
    }

    private static func isSecretKey(_ key: String) -> Bool {
        let lowered = key.lowercased()
        return lowered.contains("cookie")
            || lowered.contains("password")
            || lowered.contains("username")
    }

    // /Users/<name>/rest → ~/rest
    static func rewriteHomePaths(_ value: String) -> String {
        guard value.contains(homePrefix) else { return value }
        var result = ""
        var remainder = Substring(value)
        while let range = remainder.range(of: homePrefix) {
            result += remainder[..<range.lowerBound]
            let afterPrefix = remainder[range.upperBound...]
            if let slash = afterPrefix.firstIndex(of: "/") {
                result += "~"
                remainder = afterPrefix[slash...]
            } else {
                result += "~"
                remainder = afterPrefix[afterPrefix.endIndex...]
            }
        }
        result += remainder
        return result
    }

    // scheme://user:pass@host → scheme://host, applied to every line
    static func stripCredentials(_ value: String) -> String {
        value.split(separator: "\n", omittingEmptySubsequences: false)
            .map { line in String(stripCredentialsLine(String(line))) }
            .joined(separator: "\n")
    }

    private static func stripCredentialsLine(_ value: String) -> String {
        guard let schemeRange = value.range(of: "://") else { return value }
        let head = value[..<schemeRange.upperBound]
        let rest = value[schemeRange.upperBound...]
        // Only the part before the first path or space can hold credentials, and a password may contain "@".
        let authority = rest.prefix { $0 != "/" && !$0.isWhitespace }
        guard let at = authority.lastIndex(of: "@") else { return value }
        return String(head) + String(rest[rest.index(after: at)...])
    }
}
