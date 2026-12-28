import GrabberKit
import SwiftUI

enum YouTubeCheckNudge {
    static let message = "YouTube downloads work better with the YouTube check set up."
    static let button = "Set it up"

    static func isVisible(onboardingComplete: Bool, shield: ShieldStatus?, dismissed: Bool) -> Bool {
        guard let shield else { return false }
        return onboardingComplete && shield == .missing && !dismissed
    }
}

struct YouTubeCheckNudgeBanner: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    var body: some View {
        let visible = YouTubeCheckNudge.isVisible(
            onboardingComplete: appModel.hasCompletedOnboarding,
            shield: appModel.healthController.shieldStatus,
            dismissed: appModel.youtubeCheckNudgeDismissed
        )
        if visible {
            HStack(spacing: Spacing.s3) {
                Text(YouTubeCheckNudge.message)
                    .textRole(.body)
                    .foregroundStyle(theme.palette.text)
                Button(YouTubeCheckNudge.button) {
                    appModel.shieldSetup.present()
                }
                .appButton(.standard, width: .compact)
                Button("Dismiss") {
                    appModel.youtubeCheckNudgeDismissed = true
                }
                .appButton(.standard, width: .compact)
            }
            .padding(.horizontal, PageLayout.gutter)
            .padding(.top, Spacing.s3)
        }
    }
}
