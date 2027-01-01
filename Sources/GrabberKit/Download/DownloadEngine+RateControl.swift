import Foundation

extension DownloadEngine {
    // MARK: - Concurrency

    var cap: Int {
        if let capOverrideForTests {
            return capOverrideForTests
        }
        return dependencies.debugFlags.concurrencyCapOverride ?? preferences.maxConcurrentDownloads
    }

    // Global prefs ceiling — per-host adaptive caps are enforced via hostCapBlockedIDs.
    var effectiveCap: Int {
        cap
    }

    func blockedHostIDs(now: Date, queuedOnly: Bool) -> Set<UUID> {
        Set(jobs.filter { job in
            let stateMatches = queuedOnly ? job.state == .queued : jobNeedsProbe(job)
            guard stateMatches else { return false }
            return rateLimiter.blocked(host: RateHost(urlString: job.request.url), now: now)
        }.map(\.id))
    }

    func hostCapBlockedIDs(running: [DownloadJob], deferredIDs: Set<UUID> = []) -> Set<UUID> {
        let runningCounts = Dictionary(
            grouping: running, by: { RateHost(urlString: $0.request.url) }
        ).mapValues(\.count)
        var remaining: [RateHost: Int] = [:]
        var blocked = Set<UUID>()
        for job in jobs where job.state == .queued {
            let host = RateHost(urlString: job.request.url)
            // Only startable jobs consume a site's slot budget.
            if Scheduler.needsMetadata(title: job.title, extractor: job.extractor) {
                continue
            }
            if deferredIDs.contains(job.id) {
                continue
            }
            let left = remaining[host]
                ?? max(0, rateLimiter.adaptiveCap(for: host) - (runningCounts[host] ?? 0))
            if left == 0 {
                blocked.insert(job.id)
            } else {
                remaining[host] = left - 1
            }
        }
        return blocked
    }

    private func jobNeedsProbe(_ job: DownloadJob) -> Bool {
        job.state == .queued && Scheduler.needsMetadata(title: job.title, extractor: job.extractor)
    }

    // A host under any rate pressure gets the throttled fragment count so a retry is gentler.
    func fragmentCount(for url: String) -> Int {
        rateLimiter.state(for: RateHost(urlString: url)) == .normal
            ? dependencies.tuning.concurrentFragmentsNormal
            : dependencies.tuning.concurrentFragmentsThrottled
    }

    public func applyConcurrencyLimit() {
        rateLimiter.setPreferencesCap(cap)
        bump()
        emitSnapshot()
        evaluateSchedule()
    }

    // Test seam: drive cap deterministically without a Preferences round-trip.
    func setCap(_ value: Int?) {
        capOverrideForTests = value
        rateLimiter.setPreferencesCap(cap)
        evaluateSchedule()
    }

    func adaptiveCapForTest(_ host: RateHost) -> Int {
        rateLimiter.adaptiveCap(for: host)
    }

    func effectiveCapForTest() -> Int {
        effectiveCap
    }

    // MARK: - Network

    func startNetworkMonitoring(_ monitor: any NetworkPathMonitoring) {
        guard networkTask == nil else { return }
        networkTask = Task { [weak self] in
            for await online in monitor.stream {
                await self?.applyNetworkChange(online)
            }
        }
    }

    func applyNetworkChange(_ online: Bool) {
        guard online != isOnline else { return }
        isOnline = online
        logEvent(.networkPathChanged(online: online))
        if online {
            resumeFromNetwork()
        } else {
            parkForNetworkLoss()
        }
        bump()
        emitSnapshot()
        evaluateSchedule()
    }

    public func recheckNetwork() async -> Bool {
        let online = dependencies.networkMonitor.currentlyOnline
        applyNetworkChange(online)
        return online
    }

    private func resumeFromNetwork() {
        queueHalts.remove(.networkDown)
        for job in jobs where job.state == .waitingForNetwork {
            job.state = .queued
            move(job, toTail: true)
        }
    }

    private func parkForNetworkLoss() {
        queueHalts.insert(.networkDown)
        // A finishing job needs no network.
        for job in jobs where (job.state == .running && !job.isFinishing) || job.state == .probing {
            if job.state == .probing {
                probeTask?.cancel()
                probeInFlight = false
                job.probeWaitUntil = nil
            } else {
                childTasks[job.id]?.cancel()
            }
            job.state = .waitingForNetwork
            job.progress = nil
        }
    }

    func isOnlineForTest() -> Bool {
        isOnline
    }

    // MARK: - Circuit reset

    public func resetCircuit(_ host: RateHost) async {
        guard rateLimiter.circuitOpenHosts.contains(host) else { return }
        rateLimiter.resetCircuit(host: host, now: dependencies.clock.now)
        logEvent(.circuitReset(host: host.canonical, byUser: true))
        afterRateReset()
    }

    public func resetAllCircuits() async {
        let hosts = rateLimiter.circuitOpenHosts
        guard !hosts.isEmpty else { return }
        rateLimiter.resetAllCircuits(now: dependencies.clock.now)
        for host in hosts {
            logEvent(.circuitReset(host: host.canonical, byUser: true))
        }
        afterRateReset()
    }

    private func afterRateReset() {
        bump()
        emitSnapshot()
        evaluateSchedule()
    }
}
