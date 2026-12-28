import GrabberKit

extension ThemeKind {
    var iconFolder: String {
        switch self {
        case .aurora: "aurora"
        case .tapeDeck: "tapedeck"
        }
    }
}
