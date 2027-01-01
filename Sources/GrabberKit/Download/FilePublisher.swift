import Foundation

enum PublishError: Error, Equatable {
    case nameTaken
}

// Moves a finished file into the user's folder, never over a file the user did not choose to replace.
struct FilePublisher {
    var trash: (URL) throws -> Void = { try FileManager.default.trashItem(at: $0, resultingItemURL: nil) }
    var hasTrash: (URL) -> Bool = TrashSupport.hasTrash
    var sameVolume: (URL, URL) -> Bool = { first, second in
        // An unreadable side is left for the rename to report.
        guard let first = FileStat(first), let second = FileStat(second) else { return true }
        return first.device == second.device
    }

    // Returns 0 or the errno.
    var exclusiveRename: (URL, URL) -> Int32 = { source, final in
        renamex_np(source.path, final.path, UInt32(RENAME_EXCL)) == 0 ? 0 : errno
    }

    func finalName(for target: URL, mode: PublishMode) -> URL {
        guard mode == .newName else { return target }
        let folder = target.deletingLastPathComponent()
        let stem = target.deletingPathExtension().lastPathComponent
        var candidate = target
        var number = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            candidate = folder.appendingPathComponent("\(stem) (\(number))")
                .appendingPathExtension(target.pathExtension)
            number += 1
        }
        return candidate
    }

    // The record is on disk before the move, so a crash between them can be told apart.
    func deliver(_ record: PublishRecord, in folder: URL, to destination: URL) throws -> Receipt {
        guard FileManager.default.fileExists(atPath: destination.path) else {
            throw WorkFolderError.destinationUnavailable
        }
        let final = finalName(for: destination.appendingPathComponent(record.finalName), mode: record.mode)
        var record = record
        record.finalName = String(final.path.dropFirst(destination.path.count + 1))
        record.takenName = nil
        record.claimedName = nil
        try record.write(in: folder)
        try publish(folder.appendingPathComponent(record.source), to: final, mode: record.mode) {
            record.claimedName = true
            try record.write(in: folder)
        }
        return record.receipt(at: final)
    }

    func publish(_ file: URL, to final: URL, mode: PublishMode, claiming: () throws -> Void = {}) throws {
        let folder = final.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        guard !sameVolume(file, folder) else {
            try move(file, to: final, mode: mode, claiming: claiming)
            return
        }
        // A subfolder may link to another drive: copy there first, so the last step is still a rename.
        let staged = folder.appendingPathComponent(".mg-\(UUID().uuidString).part")
        do {
            try FileManager.default.copyItem(at: file, to: staged)
            try move(staged, to: final, mode: mode, claiming: claiming)
        } catch {
            // Best effort: the copy may never have been made, and the first error is the one to report.
            try? FileManager.default.removeItem(at: staged)
            throw error
        }
        // The file is delivered; the working folder and everything in it is deleted next.
        try? FileManager.default.removeItem(at: file)
    }

    private func move(_ file: URL, to final: URL, mode: PublishMode, claiming: () throws -> Void) throws {
        if mode == .replace {
            try replace(final, with: file)
            return
        }
        switch exclusiveRename(file, final) {
        case 0: return
        case EEXIST: throw PublishError.nameTaken
        case ENOTSUP, EINVAL: try moveOverPlaceholder(file, to: final, claiming: claiming)
        case let code: throw Self.error(code)
        }
    }

    private func replace(_ final: URL, with file: URL) throws {
        if FileManager.default.fileExists(atPath: final.path) {
            do {
                try trash(final)
            } catch {
                // Only a drive the question said has no Trash may have the old file overwritten below.
                guard (error as? CocoaError)?.code == .featureUnsupported, !hasTrash(final) else { throw error }
            }
        }
        guard rename(file.path, final.path) == 0 else { throw Self.error(errno) }
    }

    // For volumes without an exclusive rename: claim the name first, then rename over the claim.
    private func moveOverPlaceholder(_ file: URL, to final: URL, claiming: () throws -> Void) throws {
        try claiming()
        let claim = open(final.path, O_CREAT | O_EXCL | O_WRONLY, 0o644)
        guard claim >= 0 else {
            throw errno == EEXIST ? PublishError.nameTaken : Self.error(errno)
        }
        close(claim)
        guard rename(file.path, final.path) == 0 else {
            let code = errno
            unlink(final.path)
            throw Self.error(code)
        }
    }

    private static func error(_ code: Int32) -> Error {
        POSIXError(POSIXErrorCode(rawValue: code) ?? .EIO)
    }
}
