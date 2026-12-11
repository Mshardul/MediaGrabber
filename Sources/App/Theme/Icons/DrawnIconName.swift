import GrabberKit

enum DrawnIconName: String, CaseIterable {
    case pause, resume, stop, restart, lock, reveal, open, log, trash, more, grab
    case signIn = "sign-in"
    case forceStart = "force-start"
    case railAll = "rail-all"
    case railDownloading = "rail-downloading"
    case railDone = "rail-done"
    case railInactive = "rail-inactive"
}

extension ThemeKind {
    var iconFolder: String {
        switch self {
        case .aurora: "aurora"
        case .tapeDeck: "tapedeck"
        }
    }
}
