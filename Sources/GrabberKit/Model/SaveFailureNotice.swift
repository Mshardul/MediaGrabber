import Foundation

enum SaveFailureNotice {
    static func sentence(file: String, error: Error) -> String {
        let subject = subject(for: file)
        switch cause(of: error as NSError) {
        case .diskFull:
            return "\(subject) couldn't be saved because the disk is full. Free some space, then try again."
        case .notPermitted:
            return "\(subject) couldn't be saved because MediaGrabber isn't allowed to write to its app data. "
                + "Open Preferences, Advanced, App data, and allow writing to that folder."
        case .unavailable:
            return "\(subject) couldn't be saved to MediaGrabber's app data. "
                + "Check your disk, then restart MediaGrabber."
        }
    }

    private static func subject(for file: String) -> String {
        switch file {
        case "queue.json": "The download list"
        case "history.json": "Download history"
        case "columns.json": "The column layout"
        default: "App data"
        }
    }

    enum Cause {
        case diskFull
        case notPermitted
        case unavailable
    }

    static func cause(of error: NSError) -> Cause {
        if let direct = directCause(error) {
            return direct
        }
        if let underlying = error.userInfo[NSUnderlyingErrorKey] as? NSError {
            return cause(of: underlying)
        }
        return .unavailable
    }

    private static func directCause(_ error: NSError) -> Cause? {
        switch (error.domain, error.code) {
        case (NSCocoaErrorDomain, NSFileWriteOutOfSpaceError), (NSPOSIXErrorDomain, Int(ENOSPC)):
            .diskFull
        case (NSCocoaErrorDomain, NSFileWriteNoPermissionError),
             (NSPOSIXErrorDomain, Int(EACCES)),
             (NSPOSIXErrorDomain, Int(EPERM)):
            .notPermitted
        default:
            nil
        }
    }
}
