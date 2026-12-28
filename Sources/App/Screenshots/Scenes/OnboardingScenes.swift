#if DEBUG
    import GrabberKit

    @MainActor
    enum OnboardingScenes {
        static let all: [SceneSpec] = [
            scene("onboarding-ready"),
            scene("onboarding-test-failed") { $0.world.testRunPasses = false },
            scene("onboarding-not-ready") { $0.world.environment = EnvironmentReport(ytDlp: nil, ffmpeg: nil) }
        ]

        private static func scene(
            _ name: String,
            world: @escaping @MainActor (ScreenshotStage) -> Void = { _ in }
        ) -> SceneSpec {
            SceneSpec(
                name: name,
                prepare: { stage in
                    world(stage)
                    stage.model.hasCompletedOnboarding = false
                    await stage.model.refreshOnboardingState()
                },
                expect: { $0.needsOnboarding }
            )
        }
    }
#endif
