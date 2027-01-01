import GrabberKit
import SwiftUI

struct Icon: View {
    private let kind: IconKind
    private let size: IconSize
    private let tint: Color?

    @Environment(\.theme) private var theme

    init(_ kind: IconKind, size: IconSize = .standard, tint: Color? = nil) {
        self.kind = kind
        self.size = size
        self.tint = tint
    }

    var body: some View {
        drawn.alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + size.rawValue * 0.35 }
    }

    @ViewBuilder private var drawn: some View {
        if let drawing = IconLibrary.drawing(kind, theme: theme.kind) {
            DrawnIconView(
                drawing: drawing,
                palette: IconPalette(theme: theme, variant: tint.map(IconPalette.Variant.tint) ?? kind.variant),
                size: size.rawValue
            )
        } else {
            // A drawing that fails to load is logged; the control keeps its size and label.
            Color.clear
                .frame(width: size.rawValue, height: size.rawValue)
                .accessibilityHidden(true)
        }
    }
}

extension RowAction {
    var iconKind: IconKind {
        switch self {
        case .pause: .pause
        case .resume: .resume
        case .cancel: .stop
        case .forceStart: .forceStart
        case .retry: .restart
        case .retryWithCookies: .signIn
        case .enterPasscode: .lock
        case .reveal: .reveal
        case .openInBrowser: .open
        case .remove: .trash
        case .showLog: .log
        case .chooseName: .question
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
        case .chooseName: "Choose"
        }
    }
}
