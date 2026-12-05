import Foundation
import GrabberKit

enum TempFileCleanup {
    static let diagnosticsFilename = "MediaGrabber-Diagnostics.zip"

    // A force-quit or a closed share sheet leaves these behind, and both can hold private data.
    static func removeLeftovers(in folder: URL = FileManager.default.temporaryDirectory) {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return }
        for name in names where PreparedInfo.isPreparedFile(named: name) || name == diagnosticsFilename {
            try? FileManager.default.removeItem(at: folder.appendingPathComponent(name))
        }
    }
}
