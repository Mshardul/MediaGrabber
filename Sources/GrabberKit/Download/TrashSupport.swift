import Foundation

// The one answer to "does this file's drive have a Trash", for the question asked and the move made.
public enum TrashSupport {
    public static func hasTrash(_ file: URL) -> Bool {
        (try? FileManager.default.url(for: .trashDirectory, in: .userDomainMask, appropriateFor: file, create: false))
            != nil
    }
}
