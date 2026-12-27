import GrabberKit
import SwiftUI

enum IconKind: String {
    case pause, resume, cancel, forceStart, retry, retryWithCookies, enterPasscode
    case reveal, openInBrowser, remove, showLog
    case sortNeutral, sortAsc, sortDesc, filter, columnsMenu
    case warning
}

struct Icon: View {
    let kind: IconKind
    var size: CGFloat = 16

    @Environment(\.theme) private var theme

    var body: some View {
        if let name = kind.drawnName, let drawing = IconLibrary.drawing(name, theme: theme.kind) {
            DrawnIconView(drawing: drawing, palette: IconPalette(theme: theme, variant: kind.iconVariant), size: size)
        } else {
            Image(systemName: kind.systemSymbolName)
                .font(.system(size: size, weight: .medium))
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}

extension RowAction {
    var iconKind: IconKind {
        switch self {
        case .pause: .pause
        case .resume: .resume
        case .cancel: .cancel
        case .forceStart: .forceStart
        case .retry: .retry
        case .retryWithCookies: .retryWithCookies
        case .enterPasscode: .enterPasscode
        case .reveal: .reveal
        case .openInBrowser: .openInBrowser
        case .remove: .remove
        case .showLog: .showLog
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .pause: "Pause"
        case .resume: "Resume"
        case .cancel: "Cancel"
        case .forceStart: "Force start"
        case .retry: "Restart"
        case .retryWithCookies: "Restart with sign-in"
        case .enterPasscode: "Enter passcode"
        case .reveal: "Reveal in Finder"
        case .openInBrowser: "Open in browser"
        case .remove: "Remove"
        case .showLog: "Show log"
        }
    }
}
