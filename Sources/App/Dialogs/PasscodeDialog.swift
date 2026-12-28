import GrabberKit
import SwiftUI

struct PasscodeDialog: View {
    static let kind = DialogKind.info
    static let title = "Enter passcode"
    static let cancelTitle = "Cancel"
    static let confirmTitle = "Continue"

    static func message(wasRejected: Bool) -> String {
        wasRejected
            ? "That passcode didn't work. Check it and try again."
            : "Enter the passcode the owner gave you."
    }

    let appModel: AppModel

    @Environment(\.theme) private var theme
    @State private var text = ""

    private var trimmed: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var message: String {
        Self.message(wasRejected: appModel.passcodeNeeded?.wasRejected == true)
    }

    var body: some View {
        DialogCard(title: Self.title, mark: Self.kind.mark, onClose: nil) {
            Text(message)
                .textRole(.body)
                .foregroundStyle(theme.palette.dim)
                .lineLimit(1)
            PrefTextField(text: $text, placeholder: "Passcode", role: .body, focusesOnAppear: true)
                .onSubmit(submit)
        } buttons: {
            Button(Self.cancelTitle) { appModel.cancelPasscodePrompt() }
                .keyboardShortcut(.cancelAction)
                .appButton(.standard, width: .compact)
            Button(Self.confirmTitle, action: submit)
                .keyboardShortcut(.defaultAction)
                .appButton(.main, width: .compact)
                .disabled(trimmed.isEmpty)
        }
        .accessibilityLabel("\(Self.kind.name). \(Self.title). \(message)")
        .onExitCommand { appModel.cancelPasscodePrompt() }
    }

    private func submit() {
        guard !trimmed.isEmpty else { return }
        let entered = text
        Task { await appModel.submitPasscode(entered) }
    }
}
