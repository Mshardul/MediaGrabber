import SwiftUI

struct ShieldSetupSheet: View {
    @Bindable var controller: ShieldSetupController
    @Environment(\.theme) private var theme

    var body: some View {
        SkinnedSheet {
            VStack(alignment: .leading, spacing: Spacing.s4) {
                Text("Set up the YouTube check")
                    .textRole(.sectionHeading)
                    .foregroundStyle(theme.palette.headline)
                Text(Self.explanation(for: controller.state))
                    .textRole(.body)
                    .foregroundStyle(theme.palette.text)
                    .fixedSize(horizontal: false, vertical: true)
                if case let .failed(detail) = controller.state {
                    DisclosureGroup("Details") {
                        Text(detail)
                            .textRole(.data)
                            .foregroundStyle(theme.palette.dim)
                            .textSelection(.enabled)
                    }
                    .textRole(.small)
                }
                if controller.isWorking {
                    ProgressView().controlSize(.small).tint(theme.palette.accentInk)
                }
                HStack(spacing: Spacing.s3) {
                    Spacer()
                    secondaryButton
                    primaryButton
                }
            }
            .frame(width: 460)
        }
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch controller.state {
        case .idle:
            Button("Set up now") { Task { await controller.run() } }
                .appButton(.main, height: .large, width: .compact)
                .keyboardShortcut(.defaultAction)
        case .working:
            Button("Setting up…") {}
                .appButton(.main, height: .large, width: .compact)
                .disabled(true)
        case .done:
            Button("Done") { controller.dismiss() }
                .appButton(.main, height: .large, width: .compact)
                .keyboardShortcut(.defaultAction)
        case .failed:
            Button("Try again") { Task { await controller.run() } }
                .appButton(.main, height: .large, width: .compact)
                .keyboardShortcut(.defaultAction)
        }
    }

    @ViewBuilder
    private var secondaryButton: some View {
        if controller.state != .done {
            Button(controller.isWorking ? "Close" : "Not now") { controller.dismiss() }
                .appButton(.text, height: .compact)
        }
    }

    static func explanation(for state: ShieldSetupController.State) -> String {
        switch state {
        case .idle:
            "YouTube sometimes asks apps to prove they aren't a robot. The YouTube check is a small free helper "
                + "that handles this for you. Setting it up takes about a minute."
        case .working:
            "Setting up. This can take a minute."
        case .done:
            "All set. Try your download again."
        case .failed:
            "Setup didn't finish. Check your internet connection and try again."
        }
    }
}
