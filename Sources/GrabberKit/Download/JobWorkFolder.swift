import Foundation

enum WorkFolderError: Error, Equatable {
    case destinationUnavailable
}

// yt-dlp writes only here; on the destination's volume, so publishing is always a rename.
enum JobWorkFolder {
    static func prepare(
        jobID: UUID,
        destination: URL,
        locations: AppLocations,
        volumeID: (URL) -> NSObject? = Self.volumeID
    ) throws -> URL {
        let files = FileManager.default
        var isDirectory: ObjCBool = false
        guard files.fileExists(atPath: destination.path, isDirectory: &isDirectory), isDirectory.boolValue else {
            throw WorkFolderError.destinationUnavailable
        }
        var support = locations.applicationSupport.appendingPathComponent("Working", isDirectory: true)
        try files.createDirectory(at: support, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try support.setResourceValues(values)

        // A linked download folder lives on its target's volume, not the link's.
        let root = volumeID(destination.resolvingSymlinksInPath()) == volumeID(support)
            ? support
            : destination.appendingPathComponent(".MediaGrabber", isDirectory: true)
        let folder = root.appendingPathComponent(jobID.uuidString, isDirectory: true)
        // Recorded first: a crash here must not leave a folder nothing knows about.
        try WorkFolderRegistry(locations: locations).add(jobID, folder)
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    // An interrupted conversion looks finished, so the output goes while its source is still there.
    static func removeHalfConverted(in folder: URL, format: AudioFormat) throws {
        let files = FileManager.default
        let entries = try files.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
        let downloads = entries.filter { $0.deletingPathExtension().lastPathComponent == "download" }
        let notMedia: Set = ["part", "ytdl", "json", format.rawValue]
        guard downloads.contains(where: { !notMedia.contains($0.pathExtension) }) else { return }
        for output in downloads where output.pathExtension == format.rawValue {
            try files.removeItem(at: output)
        }
    }

    private static func volumeID(_ url: URL) -> NSObject? {
        (try? url.resourceValues(forKeys: [.volumeIdentifierKey]))?.volumeIdentifier as? NSObject
    }
}
