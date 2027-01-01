import Foundation

// How a download that exited cleanly ended: delivered, or not and why.
enum FinishedDownload {
    case published(Receipt)
    case awaitingChoice
    case failed(ErrorClass)
}

// What one run reported about its file.
struct RunReport {
    var fields: MediaFields?
    var streams: SelectedStreams?
    var finishedPath: String?

    var unchecked: UncheckedRecord? {
        guard let fields, let streams, let finishedPath else { return nil }
        return UncheckedRecord(source: finishedPath, fields: fields, streams: streams)
    }
}

extension DownloadEngine {
    // nil means the run was overtaken or cancelled, and nothing may be delivered.
    func finishDownload(
        id: UUID,
        runID: UUID,
        report: RunReport,
        folder: URL,
        checker: IntegrityCheck
    ) async -> FinishedDownload? {
        guard let job = jobs.first(where: { $0.id == id }) else { return nil }
        guard let found = report.unchecked, Self.isFile(URL(fileURLWithPath: found.source), inside: folder) else {
            return .failed(.unfinishedFile)
        }
        let source = URL(fileURLWithPath: found.source)
        let result = await checker.verify(
            file: source, kind: job.request.kind, selected: found.streams,
            expectedDurationSeconds: job.durationSeconds ?? found.fields.durationSeconds
        )
        let template = await FilenameTemplate.usable(job.request.filenameTemplate, log: dependencies.log)
        guard mayDeliver(job, runID: runID) else { return nil }
        job.integrityVerdict = result.verdict
        job.actualQuality = result.actualQuality
        logEvent(.fileVerified(jobID: id, verdict: "\(result.verdict)"))
        switch result.verdict {
        case .unplayable:
            discardWorkFolder(folder, id: id)
            return .failed(.unfinishedFile)
        case let .couldNotCheck(toolsMissing):
            write(found, to: folder.appendingPathComponent(UncheckedRecord.fileName), id: id)
            return .failed(toolsMissing ? .mediaToolsUnavailable : .fileCheckFailed)
        case .passed:
            return publish(job, found: found, template: template, result: result, folder: folder)
        }
    }

    private func mayDeliver(_ job: DownloadJob, runID: UUID) -> Bool {
        !isShuttingDown && !Task.isCancelled && job.runID == runID && job.state == .running
            && jobs.contains { $0.id == job.id }
    }

    private func publish(
        _ job: DownloadJob,
        found: UncheckedRecord,
        template: String,
        result: IntegrityResult,
        folder: URL
    ) -> FinishedDownload {
        let source = URL(fileURLWithPath: found.source)
        let name = FilenameTemplate.render(
            template, fields: found.fields, kind: job.request.kind,
            audioLanguage: job.request.audioLanguage, fileExtension: source.pathExtension
        )
        let destination = job.request.destFolder
        let target = destination.appendingPathComponent(name)
        do {
            let size = try Int64(source.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0)
            var record = PublishRecord(
                source: source.lastPathComponent, finalName: name, mode: .exclusive, sizeBytes: size,
                streams: found.streams, quality: result.actualQuality, lengthChecked: result.lengthChecked
            )
            if FileManager.default.fileExists(atPath: target.path) {
                // A sibling comes first: an answer about this name was never about its file.
                if isTakenBySibling(job, target) {
                    record.mode = .newName
                } else if job.pendingChoice?.name == name {
                    record.mode = job.pendingChoice?.choice == .replace ? .replace : .newName
                } else {
                    return try wait(job, record: record, name: name, folder: folder)
                }
            }
            do {
                return try .published(filePublisher.deliver(record, in: folder, to: destination))
            } catch PublishError.nameTaken {
                return try wait(job, record: record, name: name, folder: folder)
            }
        } catch {
            logEvent(.publishFailed(jobID: job.id, error: "\(error)"))
            return .failed(Self.errorClass(forFileError: error))
        }
    }

    private func wait(_ job: DownloadJob, record: PublishRecord, name: String, folder: URL) throws -> FinishedDownload {
        var record = record
        record.takenName = name
        try record.write(in: folder)
        job.nameClash = name
        return .awaitingChoice
    }

    // The folder goes only once the receipt is on disk, so a crash can never lose track of the file.
    func removeWorkFolderOnceSaved(_ id: UUID) async {
        guard await dependencies.persistence.flushNow().isEmpty else { return }
        removeWorkFolder(id)
    }

    // Waits for the run to exit, so nothing is still writing there.
    func removeWorkFolder(_ id: UUID, after run: Task<Void, Never>?) {
        Task {
            await run?.value
            // A job restarted in the meantime owns the folder again.
            guard !jobs.contains(where: { $0.id == id && $0.state != .cancelled }) else { return }
            removeWorkFolder(id)
        }
    }

    func removeWorkFolder(_ id: UUID) {
        do {
            guard let folder = try WorkFolderRegistry(locations: dependencies.locations).entries()[id] else { return }
            discardWorkFolder(folder, id: id)
        } catch {
            logEvent(.workFolderCleanupFailed(jobID: id, error: "\(error)"))
        }
    }

    func discardWorkFolder(_ folder: URL, id: UUID) {
        do {
            try WorkFolderRegistry(locations: dependencies.locations).delete(folder, id: id)
        } catch {
            logEvent(.workFolderCleanupFailed(jobID: id, error: "\(error)"))
        }
    }

    func uncheckedRecord(in folder: URL, id: UUID) -> UncheckedRecord? {
        let file = folder.appendingPathComponent(UncheckedRecord.fileName)
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        do {
            let record = try JSONDecoder().decode(UncheckedRecord.self, from: Data(contentsOf: file))
            return FileManager.default.fileExists(atPath: record.source) ? record : nil
        } catch {
            logEvent(.uncheckedRecordFailed(jobID: id, error: "\(error)"))
            return nil
        }
    }

    private func write(_ record: UncheckedRecord, to file: URL, id: UUID) {
        do {
            try JSONEncoder().encode(record).write(to: file, options: .atomic)
        } catch {
            logEvent(.uncheckedRecordFailed(jobID: id, error: "\(error)"))
        }
    }

    // Returns the jobs whose publish a quit or crash had interrupted, now saved.
    func recoverInterruptedPublishes() -> [UUID] {
        let recovery = PublishRecovery(locations: dependencies.locations, publisher: filePublisher)
        var saved: [UUID] = []
        for job in jobs where [.queued, .paused, .awaitingNameChoice].contains(job.state) {
            do {
                switch try recovery.recover(jobID: job.id, destination: job.request.destFolder) {
                case let .published(receipt):
                    markSaved(job, receipt: receipt)
                    saved.append(job.id)
                case let .waiting(name):
                    job.state = .awaitingNameChoice
                    job.nameClash = name
                case .unreachable:
                    break
                case nil where job.state == .awaitingNameChoice:
                    job.state = .failed(.unfinishedFile)
                    job.finishedAt = .now
                case nil:
                    break
                }
            } catch {
                logEvent(.publishFailed(jobID: job.id, error: "\(error)"))
                job.state = .failed(Self.errorClass(forFileError: error))
                job.finishedAt = .now
            }
        }
        return saved
    }

    func markSaved(_ job: DownloadJob, receipt: Receipt) {
        logEvent(.filePublished(jobID: job.id, path: receipt.file.path))
        job.receipt = receipt
        job.outputFiles = [receipt.file]
        job.sizeBytes = receipt.sizeBytes
        job.actualQuality = receipt.quality
        job.progress = Self.completedProgress(for: job)
        job.state = .completed
        job.finishedAt = .now
        job.nameClash = nil
        job.pendingChoice = nil
        rememberPublished(job)
    }

    // The record of an earlier run must never publish what a new run leaves half done.
    func dropPublishRecord(in folder: URL, id: UUID) {
        let file = folder.appendingPathComponent(PublishRecord.fileName)
        do {
            if FileManager.default.fileExists(atPath: file.path) {
                try FileManager.default.removeItem(at: file)
            }
        } catch {
            logEvent(.workFolderCleanupFailed(jobID: id, error: "\(error)"))
        }
    }

    static func errorClass(forFileError error: Error) -> ErrorClass {
        if error as? WorkFolderError == .destinationUnavailable {
            return .destinationUnavailable
        }
        if let code = (error as? POSIXError)?.code {
            return switch code {
            case .ENOSPC, .EDQUOT: .diskFull
            case .EACCES, .EPERM, .EROFS: .permissionDenied
            case .ENAMETOOLONG: .nameTooLong
            default: .unknown(raw: error.localizedDescription)
            }
        }
        return switch (error as? CocoaError)?.code {
        case .fileWriteOutOfSpace: .diskFull
        case .fileWriteNoPermission, .fileWriteVolumeReadOnly: .permissionDenied
        case .fileWriteInvalidFileName: .nameTooLong
        default: .unknown(raw: error.localizedDescription)
        }
    }

    private static func isFile(_ file: URL, inside folder: URL) -> Bool {
        file.resolvingSymlinksInPath().path.hasPrefix(folder.resolvingSymlinksInPath().path + "/")
            && FileManager.default.fileExists(atPath: file.path)
    }
}
