import Foundation

extension DownloadEngine {
    func launchDownload(id: UUID) {
        // Named here, not in the task, which may first run after a newer launch.
        let runID = UUID()
        let job = jobs.first { $0.id == id }
        job?.runID = runID
        job?.isFinishing = false
        let previous = childTasks[id]
        childTasks[id] = Task { [weak self] in
            // Two runs would write into one working folder.
            await previous?.value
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
        guard let folder = prepared.launch.currentDirectoryURL else { return }
        if let kept = uncheckedRecord(in: folder, id: id) {
            await checkKeptFile(id: id, runID: runID, kept: kept, prepared: prepared)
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
            id: id, runID: runID, lines: execution.lines, jobLog: prepared.jobLog
        )
        var result = await processResult
        logExit(id, result, since: started)
        removeInfoFile(prepared.infoFile)
        var finished: FinishedDownload?
        if result.exitCode == 0, !result.wasCancelled {
            finished = await finishDownload(
                id: id, runID: runID, report: outcome.report, folder: folder, checker: prepared.checker
            )
        }
        closeJobLog(prepared.jobLog, id: id, finished: finished)
        guard isCurrentRun(id, runID) else {
            return
        }
        // Cancelled after the process had exited, while the file was being checked.
        if Task.isCancelled {
            result = ProcessResult(exitCode: result.exitCode, wasCancelled: true)
        }
        recordExit(
            id,
            result,
            finished: finished,
            lastError: outcome.lastError,
            launchFailed: outcome.launchFailed && result.exitCode == 127,
            cookiesRequested: prepared.cookieArgument != nil,
            extractedZeroCookies: outcome.extractedZeroCookies,
            sawAudioOnly: outcome.sawAudioOnly
        )
    }

    private func logExit(_ id: UUID, _ result: ProcessResult, since started: ContinuousClock.Instant) {
        logEvent(.processExited(
            jobID: id, executable: "yt-dlp", code: result.exitCode,
            durationMs: Int((ContinuousClock.now - started) / .milliseconds(1))
        ))
    }

    // Restart of a download that could not be checked: nothing is downloaded again.
    private func checkKeptFile(id: UUID, runID: UUID, kept: UncheckedRecord, prepared: PreparedDownload) async {
        removeInfoFile(prepared.infoFile)
        guard let folder = prepared.launch.currentDirectoryURL else { return }
        // Needs no network, so losing it must not park the check.
        markFinishing(id, runID: runID)
        do {
            try prepared.jobLog.writeHeader()
        } catch {
            reportJobLogFailure(id, error)
        }
        let report = RunReport(fields: kept.fields, streams: kept.streams, finishedPath: kept.source)
        let finished = await finishDownload(
            id: id, runID: runID, report: report, folder: folder, checker: prepared.checker
        )
        closeJobLog(prepared.jobLog, id: id, finished: finished)
        guard isCurrentRun(id, runID) else { return }
        recordExit(
            id,
            ProcessResult(exitCode: 0, wasCancelled: Task.isCancelled),
            finished: finished,
            lastError: nil,
            launchFailed: false
        )
    }

    private func closeJobLog(_ jobLog: JobLog, id: UUID, finished: FinishedDownload?) {
        if case let .published(receipt) = finished, !receipt.lengthChecked {
            jobLog.append(.stdout("Length not checked"))
        }
        jobLog.close()
        if let error = jobLog.writeError {
            reportJobLogFailure(id, error)
        }
    }

    private func readDownloadLine(_ line: String, id: UUID, runID: UUID, into outcome: inout DownloadDrainOutcome) {
        if case let .progress(progress) = ProgressParser.parseStdout(line) {
            recordProgress(id, progress)
        }
        switch DownloadReport.parse(line) {
        case let .selected(fields, streams):
            outcome.report.fields = fields
            outcome.report.streams = streams
            if isCurrentRun(id, runID) {
                askAboutTakenName(id, fields: fields)
            }
        case .postProcessing: markFinishing(id, runID: runID)
        case let .finished(path): outcome.report.finishedPath = path
        case nil: break
        }
    }

    private func markFinishing(_ id: UUID, runID: UUID) {
        guard isCurrentRun(id, runID), let job = jobs.first(where: { $0.id == id }), !job.isFinishing else { return }
        job.isFinishing = true
        bump()
        emitSnapshot()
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
        var checker: IntegrityCheck
    }

    private func prepareDownload(id: UUID) async -> PreparedDownload? {
        guard let job = jobs.first(where: { $0.id == id }) else {
            return nil
        }
        let runID = job.runID
        let context = await makeContext(
            url: job.request.url,
            attempt: job.attempt,
            burnedClients: job.burnedPlayerClients,
            passcode: job.videoPassword
        )
        guard job.runID == runID, let folder = prepareWorkFolder(for: job) else { return nil }
        job.playerClientUsed = context.playerClient
        let cookieArgument = context.cookieArgument
        let infoFile = takePreparedInfoFile(for: job)
        let launch = ProcessLaunch(
            executableURL: dependencies.ytDlpURL,
            arguments: downloadArguments(
                for: job, cookieArgument: cookieArgument, context: context, preparedInfoPath: infoFile?.path
            ),
            environment: BundledYtDlpPlugins.launchEnvironment,
            currentDirectoryURL: folder
        )
        let redactedArgv = redactedDownloadArguments(for: job, cookieArgument: cookieArgument, context: context)
        let jobLog = await JobLog(
            id: id,
            request: job.request,
            ytDlpVersion: installedYtDlpVersion(),
            playerClient: job.playerClientUsed,
            command: redactedArgv,
            // The browser's name only: what follows it names a profile folder.
            cookieSource: cookieArgument.map { String($0.prefix { $0 != ":" }) },
            dir: dependencies.jobLogDir
        )
        return PreparedDownload(
            runner: dependencies.runner,
            launch: launch,
            redactedArgv: redactedArgv,
            jobLog: jobLog,
            cookieArgument: cookieArgument,
            infoFile: infoFile,
            checker: IntegrityCheck(
                runner: dependencies.runner, ffprobeURL: dependencies.ffprobeURL,
                isExecutable: dependencies.ffprobeIsExecutable
            )
        )
    }

    // Fails the job, with the reason, when nothing can be launched for it.
    private func prepareWorkFolder(for job: DownloadJob) -> URL? {
        // The watchdog shell would otherwise hide a missing downloader behind its own exit code.
        guard dependencies.ytDlpIsExecutable(dependencies.ytDlpURL) else {
            failBeforeLaunch(job.id, launchFailed: true, errorClass: nil)
            return nil
        }
        do {
            let folder = try JobWorkFolder.prepare(
                jobID: job.id, destination: job.request.destFolder, locations: dependencies.locations
            )
            if case let .audio(format) = job.request.kind {
                try JobWorkFolder.removeHalfConverted(in: folder, format: format)
            }
            dropPublishRecord(in: folder, id: job.id)
            return folder
        } catch WorkFolderError.destinationUnavailable {
            failBeforeLaunch(job.id, launchFailed: false, errorClass: .destinationUnavailable)
        } catch {
            failBeforeLaunch(job.id, launchFailed: false, errorClass: Self.errorClass(forFileError: error))
        }
        return nil
    }

    private func failBeforeLaunch(_ id: UUID, launchFailed: Bool, errorClass: ErrorClass?) {
        recordExit(
            id,
            ProcessResult(exitCode: launchFailed ? 127 : 1, wasCancelled: false),
            finished: nil,
            lastError: errorClass,
            launchFailed: launchFailed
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
            ffmpegURL: dependencies.ffmpegURL,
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
            ffmpegURL: dependencies.ffmpegURL,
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

    private struct DownloadDrainOutcome {
        var lastError: ErrorClass?
        var launchFailed = false
        var extractedZeroCookies = false
        var sawAudioOnly = false
        var report = RunReport()
    }

    private func drainDownload(
        id: UUID,
        runID: UUID,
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
                readDownloadLine(stdout, id: id, runID: runID, into: &outcome)
            case let .stderr(stderr):
                text = stderr
                if stderr.hasPrefix("launch failed:") {
                    outcome.launchFailed = true
                }
                if let classified = ProgressParser.classifyStderr(stderr) {
                    outcome.lastError = classified
                }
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
