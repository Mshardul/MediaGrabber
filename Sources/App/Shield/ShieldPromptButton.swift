import SwiftUI

struct ShieldPromptButton: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    var body: some View {
        Button("Restart the YouTube check") {
            Task {
                await appModel.restartShield()
                await appModel.reprobeCurrentLink()
            }
        }
        .appButton(.text, height: .compact)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
