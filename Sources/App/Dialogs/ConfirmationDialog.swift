import GrabberKit
import SwiftUI

@MainActor
protocol SuppressionStore {
    func isSuppressed(_ key: String) -> Bool
    func setSuppressed(_ key: String)
    func reset()
}

struct UserDefaultsSuppressionStore: SuppressionStore {
    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    func isSuppressed(_ key: String) -> Bool {
        defaults.bool(forKey: Self.prefix + key)
    }

    func setSuppressed(_ key: String) {
        defaults.set(true, forKey: Self.prefix + key)
    }

    private static let prefix = "mg.confirm.suppress."

    func reset() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(Self.prefix) {
            defaults.removeObject(forKey: key)
        }
    }
}

extension View {
    func confirmationOverlay(_ appModel: AppModel) -> some View {
        dialogLayer(isPresented: appModel.isQuestionPresented) {
            if let request = appModel.pendingConfirmation {
                ConfirmationDialog(request: request) { confirmed, suppress in
                    appModel.resolveConfirmation(confirmed, suppressFutures: suppress)
                }
                .id(request.id)
            } else if appModel.isPasscodePromptShown {
                PasscodeDialog(appModel: appModel)
            } else if let prompt = appModel.nameClash {
                NameClashDialog(prompt: prompt) { choice in
                    Task { await appModel.answerNameClash(choice) }
                }
                .id(prompt.jobID)
            }
        }
    }
}

struct ConfirmationDialog: View {
    let request: ConfirmationRequest
    let onResolve: (_ confirmed: Bool, _ suppressFutures: Bool) -> Void

    @Environment(\.theme) private var theme
    @State private var suppressFutures = false

    var showsCancel: Bool {
        request.showsCancel
    }

    // Esc needs its own button when no button can carry the cancel shortcut.
    private var needsEscapeButton: Bool {
        !request.showsCancel || request.prefersCancel
    }

    var body: some View {
        DialogCard(title: request.title, mark: request.kind.mark, onClose: nil) {
            message
            if !request.items.isEmpty {
                itemList
            }
            if let details = request.details {
                disclosure(details)
            }
            if request.suppressionKey != nil {
                dontAskAgain
            }
        } buttons: {
            buttons
        }
        .background {
            if needsEscapeButton {
                Button("Cancel") { onResolve(false, false) }
                    .keyboardShortcut(.cancelAction)
                    .opacity(0)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityLabel(
            ([request.kind.name, request.title, request.message] + request.items).joined(separator: ". ")
        )
        .onExitCommand { onResolve(false, false) }
    }

    private var message: some View {
        Text(request.message)
            .textRole(.body)
            .foregroundStyle(theme.palette.dim)
            .lineLimit(1)
            // A message without spaces is a link, which keeps both ends.
            .truncationMode(request.message.contains(" ") ? .tail : .middle)
    }

    private var itemList: some View {
        VStack(alignment: .leading, spacing: Spacing.s1) {
            ForEach(request.items, id: \.self) { item in
                Text(item)
                    .textRole(.data)
                    .foregroundStyle(theme.palette.dim)
            }
        }
    }

    private func disclosure(_ details: String) -> some View {
        DisclosureGroup("Details") {
            Text(details)
                .textRole(.body)
                .foregroundStyle(theme.palette.dim)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .textRole(.small)
        .foregroundStyle(theme.palette.dim)
    }

    private var dontAskAgain: some View {
        Button {
            suppressFutures.toggle()
        } label: {
            HStack(spacing: Spacing.s2) {
                CheckboxMark(isOn: suppressFutures)
                Text("Don't ask again")
                    .textRole(.small)
                    .foregroundStyle(theme.palette.dim)
            }
        }
        .checkboxButton()
        .accessibilityAddTraits(suppressFutures ? .isSelected : [])
    }

    // The filled button is rightmost and takes Return.
    @ViewBuilder private var buttons: some View {
        if request.prefersCancel {
            Button(request.confirmTitle) { onResolve(true, suppressFutures) }
                .appButton(.standard, width: .compact)
            if let cancelTitle = request.cancelTitle {
                Button(cancelTitle) { onResolve(false, false) }
                    .keyboardShortcut(.defaultAction)
                    .appButton(.main, width: .compact)
            }
        } else {
            if let cancelTitle = request.cancelTitle {
                Button(cancelTitle) { onResolve(false, false) }
                    .keyboardShortcut(.cancelAction)
                    .appButton(.standard, width: .compact)
            }
            Button(request.confirmTitle) { onResolve(true, suppressFutures) }
                .keyboardShortcut(.defaultAction)
                .appButton(request.isDestructive ? .destructive : .main, width: .compact)
        }
    }
}
