import Foundation

extension DownloadEngine {
    func launchDownload(id: UUID) {
        // Named here, not in the task, which may first run after a newer launch.
        let runID = UUID()
        jobs.first { $0.id == id }?.runID = runID
        childTasks[id] = Task { [weak self] in
            await self?.performDownload(id: id, runID: runID)
        }
    }

    func launchProbe(id: UUID) {
        guard let job = jobs.first(where: { $0.id == id }) else {
            return
        }
        let url = job.request.url
        let passcode = job.videoPassword
        let probe = dependencies.probe
        probeTask = Task { [weak self] in
            guard let self else {
                return
            }
            let result = await probeWithClientFailover(url: url, passcode: passcode) { context in
                await probe.probe(url, context: context) { [weak self] until in
                    Task { await self?.setProbeWait(id, until: until) }
                }
            }
            await recordProbeResult(id, result)
        }
    }

    func performDownload(id: UUID, runID: UUID) async {
        guard isCurrentRun(id, runID), let prepared = await prepareDownload(id: id) else {
            return
        }
        guard isCurrentRun(id, runID) else {
            removeInfoFile(prepared.infoFile)
            return
        }
        let started = ContinuousClock.now
        let execution = prepared.runner.run(prepared.launch)
        logEvent(.processLaunched(jobID: id, executable: "yt-dlp", argvRedacted: prepared.redactedArgv))
        do {
            try prepared.jobLog.writeHeader()
        } catch {
            reportJobLogFailure(id, error)
        }
        async let processResult = execution.result()
        let outcome = await drainDownload(
            id: id, lines: execution.lines, jobLog: prepared.jobLog
        )
        let result = await processResult
        logEvent(.processExited(
            jobID: id, executable: "yt-dlp", code: result.exitCode,
            durationMs: Int((ContinuousClock.now - started) / .milliseconds(1))
        ))
        prepared.jobLog.close()
        if let error = prepared.jobLog.writeError {
            reportJobLogFailure(id, error)
        }
        removeInfoFile(prepared.infoFile)
        let integrity = await runIntegrityCheck(
            id: id, result: result, runner: prepared.runner,
            ffprobeURL: prepared.ffprobeURL,
            ffprobeIsExecutable: prepared.ffprobeIsExecutable
        )
        guard isCurrentRun(id, runID) else {
            return
        }
        recordExit(
            id,
            result,
            integrity: integrity,
            lastError: outcome.lastError,
            launchFailed: outcome.launchFailed && result.exitCode == 127,
            cookiesRequested: prepared.cookieArgument != nil,
            extractedZeroCookies: outcome.extractedZeroCookies,
            sawAudioOnly: outcome.sawAudioOnly
        )
    }

    private func isCurrentRun(_ id: UUID, _ runID: UUID) -> Bool {
        jobs.first { $0.id == id }?.runID == runID
    }

    private func removeInfoFile(_ file: URL?) {
        if let file {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func reportJobLogFailure(_ id: UUID, _ error: Error) {
        guard let job = jobs.first(where: { $0.id == id }), !job.reportedLogFailure else { return }
        job.reportedLogFailure = true
        logEvent(.jobLogWriteFailed(jobID: id, error: error.localizedDescription))
    }

    private struct PreparedDownload {
        var runner: ProcessRunning
        var launch: ProcessLaunch
        var redactedArgv: [String]
        var jobLog: JobLog
        var cookieArgument: String?
        var infoFile: URL?
        var ffprobeURL: URL?
        var ffprobeIsExecutable: @Sendable (URL) -> Bool
    }

    private func prepareDownload(id: UUID) async -> PreparedDownload? {
        guard let job = jobs.first(where: { $0.id == id }) else {
            return nil
        }
        let context = await makeContext(
            url: job.request.url,
            attempt: job.attempt,
            burnedClients: job.burnedPlayerClients,
            passcode: job.videoPassword
        )
        job.playerClientUsed = context.playerClient
        let cookieArgument = context.cookieArgument
        let infoFile = takePreparedInfoFile(for: job)
        let launch = ProcessLaunch(
            executableURL: dependencies.ytDlpURL,
            arguments: downloadArguments(
                for: job, cookieArgument: cookieArgument, context: context, preparedInfoPath: infoFile?.path
            ),
            environment: BundledYtDlpPlugins.launchEnvironment
        )
        let jobLog = await JobLog(
            id: id,
            request: job.request,
            ytDlpVersion: installedYtDlpVersion(),
            playerClient: job.playerClientUsed,
            dir: dependencies.jobLogDir
        )
        return PreparedDownload(
            runner: dependencies.runner,
            launch: launch,
            redactedArgv: redactedDownloadArguments(for: job, cookieArgument: cookieArgument, context: context),
            jobLog: jobLog,
            cookieArgument: cookieArgument,
            infoFile: infoFile,
            ffprobeURL: dependencies.ffprobeURL,
            ffprobeIsExecutable: dependencies.ffprobeIsExecutable
        )
    }

    func installedYtDlpVersion() async -> String {
        let url = dependencies.ytDlpURL
        if let cached = ytDlpVersionCache, cached.url == url {
            return cached.version
        }
        guard let version = await dependencies.ytDlp.installedVersion() else {
            return dependencies.ytDlpVersion
        }
        ytDlpVersionCache = (url, version)
        return version
    }

    private func takePreparedInfoFile(for job: DownloadJob) -> URL? {
        guard let info = job.prepared else { return nil }
        job.prepared = nil
        guard info.isFresh(at: dependencies.clock.now) else { return nil }
        return try? info.write(jobID: job.id)
    }

    func downloadArguments(
        for job: DownloadJob,
        cookieArgument: String?,
        context: ExtractorContext,
        preparedInfoPath: String? = nil
    ) -> [String] {
        YtDlpArguments.build(
            for: job.request,
            options: globalOptions(),
            tuning: dependencies.tuning.ytDlp,
            cookieArgument: cookieArgument,
            context: context,
            concurrentFragments: fragmentCount(for: job.request.url),
            preparedInfoPath: preparedInfoPath
        )
    }

    func redactedDownloadArguments(
        for job: DownloadJob,
        cookieArgument: String?,
        context: ExtractorContext
    ) -> [String] {
        YtDlpArguments.redacted(
            for: job.request,
            options: globalOptions(),
            tuning: dependencies.tuning.ytDlp,
            cookieArgument: cookieArgument,
            context: context,
            concurrentFragments: fragmentCount(for: job.request.url)
        )
    }

    private func globalOptions() -> GlobalDownloadOptions {
        GlobalDownloadOptions(
            proxyURL: preferences.proxyURL,
            forceIPv4: preferences.forceIPv4,
            speedLimitKBps: preferences.effectiveSpeedLimitKBps
        )
    }

    func runIntegrityCheck(
        id: UUID,
        result: ProcessResult,
        runner: ProcessRunning,
        ffprobeURL: URL?,
        ffprobeIsExecutable: @escaping @Sendable (URL) -> Bool
    ) async -> IntegrityResult? {
        guard result.exitCode == 0, !result.wasCancelled else {
            return nil
        }
        guard let job = jobs.first(where: { $0.id == id }) else {
            return nil
        }
        guard let file = finalizedOutputFiles(for: job).first else {
            return nil
        }
        return await IntegrityCheck(
            runner: runner, ffprobeURL: ffprobeURL, isExecutable: ffprobeIsExecutable
        )
        .verify(file: file, expectedDurationSeconds: job.durationSeconds)
    }

    private struct DownloadDrainOutcome {
        var lastError: ErrorClass?
        var launchFailed = false
        var extractedZeroCookies = false
        var sawAudioOnly = false
    }

    private func drainDownload(
        id: UUID,
        lines: AsyncStream<ProcessLine>,
        jobLog: JobLog
    ) async -> DownloadDrainOutcome {
        var outcome = DownloadDrainOutcome()
        for await line in lines {
            jobLog.append(line)
            let text: String
            switch line {
            case let .stdout(stdout):
                text = stdout
                if case let .progress(progress) = ProgressParser.parseStdout(stdout) {
                    recordProgress(id, progress)
                }
            case let .stderr(stderr):
                text = stderr
                if stderr.hasPrefix("launch failed:") {
                    outcome.launchFailed = true
                }
                if let classified = ProgressParser.classifyStderr(stderr) {
                    outcome.lastError = classified
                }
            }
            if let path = ProgressParser.captureOutputPath(from: text) {
                recordOutputPath(id, path)
            }
            if text.contains("Extracted 0 cookies") {
                outcome.extractedZeroCookies = true
            }
            if text.localizedCaseInsensitiveContains("audio only") {
                outcome.sawAudioOnly = true
            }
        }
        return outcome
    }
}
