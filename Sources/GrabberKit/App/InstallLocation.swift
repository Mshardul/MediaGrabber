import Foundation

public enum InstallMoveError: Error, Equatable {
    case destinationExists
}

public enum InstallLocation {
    public static let updateBlockedMessage =
        "Move MediaGrabber into Applications before it can update itself."
    public static let moveTitle = "Move MediaGrabber to Applications?"
    public static let moveMessage = "It can't update itself from where it is now."
    public static let alreadyThereTitle = "Already in Applications"
    public static let alreadyThereMessage = "Quit this copy and open the one in Applications."
    public static let moveFailedTitle = "Couldn't move MediaGrabber"
    public static let moveFailedMessage = "Drag it into your Applications folder."
    public static let relaunchFailedTitle = "MediaGrabber couldn't restart"
    public static let relaunchFailedMessage = "Quit MediaGrabber, then open it again from your Applications folder."

    public static func canReplaceItself(bundleURL: URL, userApplications: URL) -> Bool {
        let path = resolvedPath(bundleURL)
        return applicationsRoots(userApplications: userApplications).contains { root in
            path == root || path.hasPrefix(root + "/")
        }
    }

    public static func destination(
        bundleURL: URL,
        userApplications: URL,
        systemApplicationsWritable: Bool
    ) -> URL {
        let root = systemApplicationsWritable
            ? URL(fileURLWithPath: "/Applications", isDirectory: true)
            : userApplications
        return root.appendingPathComponent(bundleURL.lastPathComponent, isDirectory: true)
    }

    public static func move(
        bundleURL: URL,
        to destination: URL,
        fileManager: FileManager = .default
    ) throws {
        let parent = destination.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: parent.path) {
            try fileManager.createDirectory(at: parent, withIntermediateDirectories: true)
        }
        if fileManager.fileExists(atPath: destination.path) {
            throw InstallMoveError.destinationExists
        }
        try fileManager.moveItem(at: bundleURL, to: destination)
    }

    private static func applicationsRoots(userApplications: URL) -> [String] {
        ["/Applications", resolvedPath(userApplications)]
    }

    private static func resolvedPath(_ url: URL) -> String {
        url.resolvingSymlinksInPath().standardizedFileURL.path
    }
}
