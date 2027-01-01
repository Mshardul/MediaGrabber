import Foundation

// What each event writes after its name.
extension LogEvent {
    var fields: [String: String] {
        switch self {
        case let .toolsResolved(version, path):
            ["yt_dlp_version": version, "yt_dlp_path": path]
        case .appLaunched, .workFolderListRebuilt:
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
        case let .fileOpenFailed(jobID, error):
            ["job_id": jobID.uuidString, "error": error]
        case let .showLogTargetMissing(jobID):
            ["job_id": jobID.uuidString]
        case let .revealFileMissing(file):
            ["file": file]
        case .downloadPageOpenFailed, .webPageOpenFailed:
            [:]
        case let .jobLogWriteFailed(_, error):
            ["error": error]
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
        case let .playerClientFetchFailed(error), let .pluginCopyFailed(error), let .relaunchFailed(error),
             let .diagnosticsShareFailed(error), let .updateCheckFailed(error),
             let .lastCheckUnreadable(error):
            ["error": error]
        case let .filenameFormatReplaced(format):
            ["format": format]
        case let .publishFailed(_, error), let .workFolderCleanupFailed(_, error),
             let .uncheckedRecordFailed(_, error):
            ["error": error]
        case let .nameChoiceMade(_, choice):
            ["choice": choice]
        case let .fileVerified(_, verdict):
            ["verdict": verdict]
        case let .filePublished(_, path):
            ["path": path]
        case let .workFolderSwept(_, reason):
            ["reason": reason]
        case let .workFolderSweepFailed(error):
            ["error": error]
        case let .licenseTextMissing(id):
            ["id": id]
        case let .licenseTextUnreadable(id, error):
            ["id": id, "error": error]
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
