import SwiftUI

struct ShieldPromptButton: View {
    let prompt: ShieldSetupController.ProbePrompt

    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    var body: some View {
        Button(prompt == .setUp ? "Set up the YouTube check" : "Restart the YouTube check") {
            switch prompt {
            case .setUp:
                appModel.shieldSetup.present()
            case .restart:
                Task {
                    await appModel.restartShield()
                    await appModel.reprobeCurrentLink()
                }
            }
        }
        .appButton(.text, height: .compact)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
