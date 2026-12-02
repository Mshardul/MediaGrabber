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
    case revealTargetMissing(jobID: UUID)
    case showLogTargetMissing(jobID: UUID)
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
        case .revealTargetMissing: "reveal.target_missing"
        case .showLogTargetMissing: "show_log.target_missing"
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
        case .consumerStreamEnded: .ui
        case .revealTargetMissing, .showLogTargetMissing: .ui
        case .jobDuplicateSubmitPrompted, .jobDuplicateSubmitConfirmed,
             .jobDuplicateSubmitCancelled: .ui
        case .hostRateStateChanged, .circuitOpened, .circuitReset,
             .adaptiveConcurrencyChanged, .networkPathChanged, .hostBlockOverridden: .scheduler
        case .shieldStarted, .shieldExited, .shieldRestarted, .shieldMissing, .shieldNoFreePort: .deps
        case .playerClientFetchFailed, .toolsResolved: .deps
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
        case let .hostBlockOverridden(_, jobID): jobID
        case .playlistEnqueued: nil
        default: nil
        }
    }

    var fields: [String: String] {
        switch self {
        case let .toolsResolved(version, path):
            ["yt_dlp_version": version, "yt_dlp_path": path]
        case .appLaunched:
            [:]
        case let .probeCompleted(url, title, ok, reason):
            probeFields(url: url, title: title, ok: ok, reason: reason)
        case let .probeProcess(argv, exitCode, durationMs, stderrExcerpt, outcome):
            [
                "argv": argv.joined(separator: " "), "exit_code": String(exitCode),
                "duration_ms": String(durationMs), "stderr": stderrExcerpt, "outcome": outcome
            ]
        case let .probeAttempt(url, attempt, client, outcome, retrying):
            [
                "url": url, "attempt": String(attempt), "client": client ?? "-",
                "outcome": outcome, "retrying": retrying ? "true" : "false"
            ]
        case let .jobStateChanged(_, from, to):
            ["from": from, "to": to]
        case let .processLaunched(_, executable, argvRedacted):
            ["executable": executable, "argv": argvRedacted.joined(separator: " ")]
        case let .processExited(_, executable, code, durationMs):
            exitFields(executable: executable, code: code, durationMs: durationMs)
        case let .jobAttemptFailed(_, errorKey, detail, client, attempt, retrying):
            [
                "error": errorKey, "detail": detail, "client": client ?? "-",
                "attempt": String(attempt), "retrying": retrying ? "true" : "false"
            ]
        case let .jobEnqueued(_, url, queuePosition):
            ["url": url, "queue_position": String(queuePosition)]
        case let .playlistEnqueued(groupID, count):
            ["group_id": groupID.uuidString, "count": String(count)]
        case let .jobStartedByScheduler(_, running, cap):
            ["running": String(running), "cap": String(cap)]
        case .jobPaused, .jobResumed:
            [:]
        case let .jobRemoved(_, wasRunning):
            ["was_running": wasRunning ? "true" : "false"]
        case let .jobForceStarted(_, evicted):
            ["evicted": evicted?.uuidString ?? ""]
        case let .jobDeferred(_, until, reason):
            deferredFields(until: until, reason: reason)
        case .jobRetried:
            [:]
        case let .persistenceLoaded(file, count):
            ["file": file, "count": String(count)]
        case let .persistenceCorrupt(file):
            ["file": file]
        case let .persistenceSchemaAhead(file):
            ["file": file]
        case let .persistenceWriteFailed(file, error):
            ["file": file, "error": error]
        case let .persistenceRecovered(file):
            ["file": file]
        case .consumerStreamEnded:
            [:]
        case let .revealTargetMissing(jobID):
            ["job_id": jobID.uuidString]
        case let .showLogTargetMissing(jobID):
            ["job_id": jobID.uuidString]
        case let .jobDuplicateSubmitPrompted(existing):
            ["existing": existing.uuidString]
        case .jobDuplicateSubmitConfirmed, .jobDuplicateSubmitCancelled:
            [:]
        case let .hostRateStateChanged(host, from, to):
            ["host": host, "from": from, "to": to]
        case let .circuitOpened(host, strikes):
            ["host": host, "strikes": String(strikes)]
        case let .circuitReset(host, byUser):
            ["host": host, "by_user": byUser ? "true" : "false"]
        case let .adaptiveConcurrencyChanged(host, from, to, reason):
            ["host": host, "from": String(from), "to": String(to), "reason": reason]
        case let .networkPathChanged(online):
            ["online": online ? "true" : "false"]
        case let .hostBlockOverridden(host, _):
            ["host": host]
        case let .shieldStarted(port):
            ["port": String(port)]
        case let .shieldExited(code):
            ["code": String(code)]
        case let .shieldRestarted(reason):
            ["reason": reason]
        case .shieldMissing:
            [:]
        case .shieldNoFreePort:
            [:]
        case let .playerClientFetchFailed(error):
            ["error": error]
        }
    }

    private func exitFields(executable: String, code: Int32, durationMs: Int?) -> [String: String] {
        var fields = ["executable": executable, "code": String(code)]
        fields["duration_ms"] = durationMs.map(String.init)
        return fields
    }

    private func probeFields(url: String, title: String?, ok: Bool, reason: String?) -> [String: String] {
        var fields = ["url": url, "title": title ?? "", "ok": ok ? "true" : "false"]
        fields["reason"] = reason
        return fields
    }

    private func deferredFields(until: Date, reason: DeferReason) -> [String: String] {
        var fields = ["until": ISO8601DateFormatter().string(from: until)]
        switch reason {
        case let .backoff(attempt):
            fields["reason"] = "backoff"
            fields["attempt"] = String(attempt)
        case let .hostCooldown(host, strikes):
            fields["reason"] = "host_cooldown"
            fields["host"] = host
            fields["strikes"] = String(strikes)
        }
        return fields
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
        guard let at = rest.firstIndex(of: "@") else { return value }
        let authority = rest[..<at]
        // Only strip when the userinfo looks like credentials (contains ':' or no '/').
        guard !authority.contains("/") else { return value }
        return String(head) + String(rest[rest.index(after: at)...])
    }
}
