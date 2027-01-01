import Foundation

// Finishes, or recognises, a publish that a quit or crash interrupted.
struct PublishRecovery {
    enum Outcome: Equatable {
        case published(Receipt)
        case waiting(String)
        // The drive holding the files is away, so nothing can be said about them yet.
        case unreachable
    }

    let locations: AppLocations
    var publisher = FilePublisher()

    func recover(jobID: UUID, destination: URL) throws -> Outcome? {
        let files = FileManager.default
        guard let folder = try WorkFolderRegistry(locations: locations).entries()[jobID] else { return nil }
        guard WorkFolderRegistry.isReachable(folder) else { return .unreachable }
        let recordFile = folder.appendingPathComponent(PublishRecord.fileName)
        guard files.fileExists(atPath: recordFile.path) else { return nil }
        var record = try JSONDecoder().decode(PublishRecord.self, from: Data(contentsOf: recordFile))
        // Source first: while it is here nothing was moved, whatever sits at the final name.
        if files.fileExists(atPath: folder.appendingPathComponent(record.source).path) {
            if let taken = record.takenName {
                return .waiting(taken)
            }
            if record.mode != .replace {
                record.mode = .newName
            }
            try removeClaim(of: record, in: destination)
            return try .published(publisher.deliver(record, in: folder, to: destination))
        }
        let final = destination.appendingPathComponent(record.finalName)
        let size = try? final.resourceValues(forKeys: [.fileSizeKey]).fileSize
        return size.map(Int64.init) == record.sizeBytes ? .published(record.receipt(at: final)) : nil
    }

    // A crash between claiming a name and moving onto it leaves an empty file of ours there.
    private func removeClaim(of record: PublishRecord, in destination: URL) throws {
        guard record.claimedName == true else { return }
        let claim = destination.appendingPathComponent(record.finalName)
        guard FileManager.default.fileExists(atPath: claim.path),
              try claim.resourceValues(forKeys: [.fileSizeKey]).fileSize == 0
        else { return }
        try FileManager.default.removeItem(at: claim)
    }
}
