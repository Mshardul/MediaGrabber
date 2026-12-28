import AppKit

extension IconKind {
    var systemSymbolName: String {
        switch self {
        case .pause: "pause.fill"
        case .resume: "play.fill"
        case .cancel: "xmark"
        case .forceStart: "arrow.up.to.line"
        case .retry: "arrow.clockwise"
        case .retryWithCookies: "key.fill"
        case .enterPasscode: "lock.fill"
        case .reveal: "folder"
        case .openInBrowser: "globe"
        case .remove: "trash"
        case .showLog: "doc.text"
        case .sortNeutral: "arrow.up.arrow.down"
        case .sortAsc: "chevron.up"
        case .sortDesc: "chevron.down"
        case .filter: "line.3.horizontal.decrease.circle"
        case .columnsMenu: "tablecells"
        case .warning: "exclamationmark.triangle.fill"
        case .check: "checkmark"
        case .close: "xmark"
        case .dragLink: "hand.draw"
        case .shareExtension: "puzzlepiece.extension"
        case .checkboxOn: "checkmark.square.fill"
        case .checkboxOff: "square"
        case .success: "checkmark.circle.fill"
        case .alert: "exclamationmark"
        case .disclosureOpen: "chevron.down"
        case .disclosureClosed: "chevron.right"
        }
    }

    var symbolWeight: NSFont.Weight {
        switch self {
        case .check, .disclosureOpen, .disclosureClosed: .semibold
        case .alert: .bold
        default: .medium
        }
    }

    func nsImage(pointSize: CGFloat) -> NSImage? {
        NSImage(systemSymbolName: systemSymbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(NSImage.SymbolConfiguration(pointSize: pointSize, weight: symbolWeight))
    }
}
