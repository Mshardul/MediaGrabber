#if DEBUG
    import Foundation
    import GrabberKit

    // The chip dialogs, one scene for each state they can be in.
    @MainActor
    enum IssueScenes {
        static let all: [SceneSpec] = [
            healthy, several, busy, damaged, offline, restarting, unsavedList, actionFailed, confirmation
        ]

        private static var healthy: SceneSpec {
            scene("issues-healthy", .storage)
        }

        private static var several: SceneSpec {
            scene("issues-several", .connection) { state, now in
                state.hostRateSummary = [
                    RateHost(urlString: "https://vimeo.com/1"): HostRateDisplayState(
                        state: .circuitOpen(since: now, strikes: 3),
                        lastErrorKey: nil,
                        concurrencyReducedToOne: false
                    ),
                    RateHost(urlString: "https://youtube.com/watch?v=1"): HostRateDisplayState(
                        state: .cooldown(until: now.addingTimeInterval(269), strikes: 1),
                        lastErrorKey: nil,
                        concurrencyReducedToOne: true
                    )
                ]
            }
        }

        private static var busy: SceneSpec {
            scene("issues-busy", .tools, change: { state, _ in state.shieldStatus = .down }, raise: { stage in
                stage.model.healthController.setBusy(true, for: .checkStopped)
            })
        }

        // Set on the health inputs, so the Blocked form shows without onboarding taking over.
        private static var damaged: SceneSpec {
            scene("issues-damaged", .tools, change: { state, _ in state.shieldStatus = .missing }, raise: { stage in
                stage.model.healthController.inputs.tools = EnvironmentReport(
                    ytDlp: nil,
                    ffmpeg: DummyWorld.readyEnvironment.ffmpeg,
                    ffprobe: DummyWorld.readyEnvironment.ffprobe
                )
                stage.model.healthController.inputs.canReplaceItself = false
            })
        }

        private static var offline: SceneSpec {
            scene("issues-offline", .connection) { state, _ in
                state.isOnline = false
                state.queueHalt = .networkDown
            }
        }

        private static var restarting: SceneSpec {
            scene("issues-restarting", .tools) { state, _ in state.shieldStatus = .restarting }
        }

        private static var unsavedList: SceneSpec {
            scene("issues-unsaved-list", .storage, raise: { stage in
                stage.model.healthController.listCannotBeSaved(
                    file: URL(fileURLWithPath: "/Users/example/MediaGrabber/queue.json"),
                    now: stage.now
                )
            })
        }

        private static var actionFailed: SceneSpec {
            scene("issues-action-failed", .connection, change: { state, _ in state.isOnline = false }, raise: { stage in
                stage.model.alertCenter.enqueue(
                    AlertItem(level: .problem, text: "Still offline.", staysUntilClosed: true)
                )
            })
        }

        private static var confirmation: SceneSpec {
            scene("issues-confirmation", .tools, raise: { stage in
                stage.model.healthController.inputs.canReplaceItself = false
                stage.model.pendingConfirmation = AppModelDialogs.moveToApplicationsConfirmation()
            })
        }

        private static func scene(
            _ name: String,
            _ category: HealthCategory,
            change: @escaping @MainActor (inout DummyQueueState, Date) -> Void = { _, _ in },
            raise: @escaping @MainActor (ScreenshotStage) -> Void = { _ in }
        ) -> SceneSpec {
            SceneSpec(
                name: name,
                prepare: { stage in
                    var state = ScreenshotJobs.mixed(now: stage.now)
                    change(&state, stage.now)
                    await TableScenes.showTable(stage, state: state)
                },
                interact: { stage in
                    raise(stage)
                    stage.model.openHealthCategory = category
                },
                expect: { $0.openHealthCategory == category }
            )
        }
    }
#endif
