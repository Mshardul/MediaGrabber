import GrabberKit
import SwiftUI

struct NameClashDialog: View {
    static let kind = DialogKind.warning
    static let title = "A file with this name is already here"
    static let skipTitle = "Skip"
    static let replaceTitle = "Replace"
    static let keepBothTitle = "Keep both"

    let prompt: NameClashPrompt
    let onAnswer: (NameChoice?) -> Void

    @Environment(\.theme) private var theme

    var body: some View {
        DialogCard(title: Self.title, mark: Self.kind.mark, onClose: nil) {
            Text(prompt.message)
                .textRole(.body)
                .foregroundStyle(theme.palette.dim)
                .lineLimit(1)
                .truncationMode(.middle)
        } buttons: {
            Button(Self.skipTitle) { onAnswer(.skip) }
                .appButton(.text, width: .compact)
            Spacer(minLength: 0)
            Button(Self.replaceTitle) { onAnswer(.replace) }
                .appButton(.standard, width: .compact)
            Button(Self.keepBothTitle) { onAnswer(.keepBoth) }
                .keyboardShortcut(.defaultAction)
                .appButton(.main, width: .compact)
        }
        .background {
            // Esc leaves the question for later, and no visible button does that.
            Button("Later") { onAnswer(nil) }
                .keyboardShortcut(.cancelAction)
                .opacity(0)
                .accessibilityHidden(true)
        }
        .accessibilityLabel("\(Self.kind.name). \(Self.title). \(prompt.message)")
        .onExitCommand { onAnswer(nil) }
    }
}
