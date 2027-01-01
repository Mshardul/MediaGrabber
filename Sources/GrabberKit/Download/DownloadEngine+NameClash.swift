import Foundation

extension DownloadEngine {
    public func resolveNameClash(_ id: UUID, _ choice: NameChoice) async {
        guard let job = jobs.first(where: { $0.id == id }), let name = job.nameClash else { return }
        // A kept download whose drive is away goes on waiting.
        if job.state == .awaitingNameChoice, choice != .skip,
           !FileManager.default.fileExists(atPath: job.request.destFolder.path)
        {
            return
        }
        logEvent(.nameChoiceMade(jobID: id, choice: choice.rawValue))
        switch job.state {
        case .running:
            job.nameClash = nil
            if choice == .skip {
                await cancel(id)
            } else {
                job.pendingChoice = PendingChoice(choice: choice, name: name)
                bump()
                emitSnapshot()
            }
        case .awaitingNameChoice:
            job.nameClash = nil
            if choice == .skip {
                markCancelled(id)
                removeWorkFolder(id, after: nil)
            } else {
                publishWaiting(job, mode: choice == .replace ? .replace : .newName)
            }
        case .queued, .probing, .paused, .waitingForNetwork, .cooldown, .completed, .cancelled, .failed:
            break
        }
    }

    // Asks as soon as the name is known, so the answer is usually in before the download ends.
    func askAboutTakenName(_ id: UUID, fields: MediaFields) {
        guard let job = jobs.first(where: { $0.id == id }), job.pendingChoice == nil, job.nameClash == nil else {
            return
        }
        guard let name = job.request.expectedName(for: fields) else { return }
        let target = job.request.destFolder.appendingPathComponent(name)
        guard FileManager.default.fileExists(atPath: target.path), !isTakenBySibling(job, target) else { return }
        if let preset = job.presetChoice {
            job.pendingChoice = PendingChoice(choice: preset, name: name)
            job.presetChoice = nil
            return
        }
        job.nameClash = name
        bump()
        emitSnapshot()
    }

    // Another video of the same playlist is numbered without asking, so neither is lost.
    func isTakenBySibling(_ job: DownloadJob, _ target: URL) -> Bool {
        guard let group = job.playlistGroupID, let taken = FileStat(target) else { return false }
        // By file, not by path: the disk may ignore case.
        return publishedFiles[group, default: [:]].contains { $0.key != job.id && FileStat($0.value) == taken }
    }

    // Kept apart from the rows, so a sibling that was removed is still known.
    func rememberPublished(_ job: DownloadJob) {
        guard let group = job.playlistGroupID, let file = job.receipt?.file else { return }
        publishedFiles[group, default: [:]][job.id] = file
    }

    private func publishWaiting(_ job: DownloadJob, mode: PublishMode) {
        do {
            let registry = WorkFolderRegistry(locations: dependencies.locations)
            guard let folder = try registry.entries()[job.id] else { throw WorkFolderError.destinationUnavailable }
            let file = folder.appendingPathComponent(PublishRecord.fileName)
            var record = try JSONDecoder().decode(PublishRecord.self, from: Data(contentsOf: file))
            record.mode = mode
            // Another video of the playlist may have taken the name since the question was asked.
            let target = job.request.destFolder.appendingPathComponent(record.finalName)
            if mode == .replace, isTakenBySibling(job, target) {
                record.mode = .newName
            }
            let receipt = try filePublisher.deliver(record, in: folder, to: job.request.destFolder)
            markSaved(job, receipt: receipt)
            finishTerminal()
            let id = job.id
            Task { await removeWorkFolderOnceSaved(id) }
        } catch {
            logEvent(.publishFailed(jobID: job.id, error: "\(error)"))
            job.state = .failed(Self.errorClass(forFileError: error))
            job.finishedAt = .now
            finishTerminal()
        }
    }

    var filePublisher: FilePublisher {
        FilePublisher(trash: dependencies.trash)
    }
}
