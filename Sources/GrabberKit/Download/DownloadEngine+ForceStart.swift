import Foundation

public extension DownloadEngine {
    func willForceStartEvict(_ id: UUID) async -> Bool {
        guard let job = jobs.first(where: { $0.id == id }),
              job.state == .queued || isCooldownState(job.state)
        else { return false }
        return runningJobs().count >= effectiveCap && oldestStartedRunningJob() != nil
    }

    func forceStart(_ id: UUID) async {
        guard let forced = jobs.first(where: { $0.id == id }),
              forced.state == .queued || isCooldownState(forced.state)
        else { return }

        let host = RateHost(urlString: forced.request.url)
        if rateLimiter.blocked(host: host, now: dependencies.clock.now) {
            logEvent(.hostBlockOverridden(host: host.canonical, jobID: id))
        }
        if isCooldownState(forced.state) {
            forced.state = .queued
        }
        forced.cooldownUntil = nil
        cancelDeferral(id)

        let victim = runningJobs().count >= effectiveCap ? oldestStartedRunningJob() : nil
        if let victim {
            move(victim, toTail: true)
            victim.state = .queued
            victim.progress = nil
        }
        move(forced, toTail: false)
        forced.state = .running
        forced.startedAt = .now

        bump()
        emitSnapshot()
        logEvent(.jobForceStarted(id: id, evicted: victim?.id))

        if let victim {
            childTasks[victim.id]?.cancel()
        }
        launchDownload(id: id)
        evaluateSchedule()
    }
}
