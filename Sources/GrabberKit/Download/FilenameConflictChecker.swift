import Foundation

public enum FilenameConflictChecker {
    public static func checkConflict(
        filename: String,
        in folder: URL
    ) -> (exists: Bool, conflictingURL: URL?) {
        let fileURL = folder.appendingPathComponent(filename)
        let exists = FileManager.default.fileExists(atPath: fileURL.path)
        return (exists, exists ? fileURL : nil)
    }
}
