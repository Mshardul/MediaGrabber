import Foundation

extension DownloadEngine {
    // An unread list would make every folder look unowned, so nothing is deleted then.
    func sweepWorkFolders() {
        guard dependencies.persistence.didLoadCleanly else { return }
        do {
            let outcomes = try WorkFolderSweep.run(
                jobs: jobs,
                registry: WorkFolderRegistry(locations: dependencies.locations),
                retentionDays: preferences.unfinishedFileRetentionDays,
                now: dependencies.clock.now
            )
            for outcome in outcomes {
                if let error = outcome.error {
                    logEvent(.workFolderCleanupFailed(jobID: outcome.id, error: "\(error)"))
                } else {
                    logEvent(.workFolderSwept(jobID: outcome.id, reason: outcome.reason.rawValue))
                }
            }
        } catch {
            logEvent(.workFolderSweepFailed(error: "\(error)"))
        }
    }

    func repairWorkFolderList() {
        do {
            if try WorkFolderRegistry(locations: dependencies.locations).repairIfDamaged() {
                logEvent(.workFolderListRebuilt)
            }
        } catch {
            logEvent(.workFolderSweepFailed(error: "\(error)"))
        }
    }

    func sweepDaily() {
        sweepTask?.cancel()
        let clock = dependencies.clock
        sweepTask = Task { [weak self] in
            while !Task.isCancelled {
                await clock.sleep(until: clock.now.addingTimeInterval(86400))
                guard !Task.isCancelled, let self else { return }
                await sweepWorkFolders()
            }
        }
    }
}
