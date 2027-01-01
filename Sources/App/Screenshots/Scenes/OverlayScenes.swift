#if DEBUG
    import Foundation
    import GrabberKit

    @MainActor
    enum OverlayScenes {
        // Every confirmation builder and the scenes that show it; a test fails when a builder is missing here.
        static let dialogScenes: [String: [String]] = [
            "duplicateConfirmation": [
                "dialog-duplicate-completed", "dialog-duplicate-queued", "dialog-duplicate-restart"
            ],
            "revealMissingConfirmation": ["dialog-reveal-missing"],
            "showLogMissingNotice": ["dialog-log-missing"],
            "incomingLinkBusyConfirmation": ["dialog-incoming-link-busy"],
            "incomingLinkSchemeFailureNotice": ["dialog-incoming-link-failed"],
            "forceStartEvictionConfirmation": ["dialog-force-start"],
            "removeConfirmation": ["dialog-remove", "dialog-remove-many"],
            "deleteWaitingConfirmation": ["dialog-delete-waiting"],
            "playlistCancelAllConfirmation": ["dialog-playlist-cancel-all"],
            "sortOverwriteConfirmation": ["dialog-sort-overwrite"],
            "batchCancelConfirmation": ["dialog-batch-cancel"],
            "signInSiteConfirmation": ["dialog-sign-in-site"],
            "moveToApplicationsConfirmation": ["dialog-move-to-applications"],
            "alreadyInApplicationsNotice": ["dialog-already-in-applications"],
            "moveFailedNotice": ["dialog-move-failed"],
            "relaunchFailedNotice": ["dialog-relaunch-failed"],
            "uninstallFailedNotice": ["dialog-uninstall-failed"],
            "uninstallIncompleteNotice": ["dialog-uninstall-incomplete"],
            "shareFailedNotice": ["dialog-share-failed"],
            "uninstallConfirmation": ["dialog-uninstall"],
            "resetSettingsConfirmation": ["dialog-reset-settings"],
            "shareDiagnosticsConfirmation": ["dialog-share-diagnostics"],
            "licenseMissingNotice": ["dialog-license-missing"]
        ]

        // The picker is a window of its own; banners, alerts and dialogs are drawn inside.
        static let all: [SceneSpec] = playlistPicker.map { shownAsSheet($0) } + banners + alerts
            + IssueScenes.all + dialogs + [license, passcode]

        private static func shownAsSheet(_ scene: SceneSpec) -> SceneSpec {
            var sheet = scene
            sheet.overlays = 1
            return sheet
        }

        private static var playlistPicker: [SceneSpec] {
            [
                ("picker-playlist", []),
                ("picker-playlist-partial", ["playlistPicker.partialSelection"]),
                ("picker-playlist-filtered", ["playlistPicker.filter"])
            ].map { name, hooks in
                SceneSpec(
                    name: name,
                    interact: {
                        await HomeScenes.check(
                            ScreenshotLinks.playlistURL,
                            answer: .playlist(ScreenshotLinks.playlist),
                            on: $0
                        )
                    },
                    hooks: hooks,
                    expect: { $0.isPlaylistPickerPresented }
                )
            }
        }

        private static var passcode: SceneSpec {
            SceneSpec(
                name: "dialog-passcode",
                interact: {
                    await HomeScenes.check(HomeScenes.recordingURL, answer: .failure(.passcodeRequired), on: $0)
                },
                expect: { $0.isPasscodePromptShown }
            )
        }

        private static var banners: [SceneSpec] {
            [
                banner("banner-network") { ScreenshotJobs.halted(.networkDown, now: $0) },
                banner("banner-circuit") { ScreenshotJobs.halted(.circuitOpen, now: $0) },
                banner("banner-shield") { ScreenshotJobs.shield(.down, now: $0) }
            ]
        }

        private static var alerts: [SceneSpec] {
            [
                SceneSpec(
                    name: "alert",
                    prepare: { await TableScenes.showTable($0, state: finishing(in: .empty, done: false, now: $0.now))
                    },
                    interact: { await $0.show(finishing(in: .empty, done: true, now: $0.now)) },
                    expect: { !$0.alertCenter.items.isEmpty }
                ),
                SceneSpec(
                    name: "alert-with-banner",
                    prepare: { stage in
                        let offline = ScreenshotJobs.halted(.networkDown, now: stage.now)
                        await TableScenes.showTable(stage, state: finishing(in: offline, done: false, now: stage.now))
                    },
                    interact: { stage in
                        let offline = ScreenshotJobs.halted(.networkDown, now: stage.now)
                        await stage.show(finishing(in: offline, done: true, now: stage.now))
                    },
                    expect: { !$0.alertCenter.items.isEmpty && $0.bannerContent != nil }
                ),
                raised("alerts-many", [
                    AlertItem(level: .healthy, text: "Sourdough, start to finish saved", staysUntilClosed: true),
                    AlertItem(level: .warning, text: "Only a video can be moved.", staysUntilClosed: true),
                    AlertItem(level: .problem, text: "Couldn't restart the YouTube check.", staysUntilClosed: true),
                    revealable("Weeknight cooking: 100 videos saved")
                ]),
                raised("alert-long", [
                    revealable("A very long walk through the old harbour town, all four hours of it, in the rain saved")
                ]),
                SceneSpec(
                    name: "alert-over-dialog",
                    prepare: { await TableScenes.showTable($0) },
                    interact: { stage in
                        stage.model.pendingConfirmation = AppModelDialogs.removeConfirmation(count: 1)
                        stage.model.alertCenter.enqueue(revealable("Sourdough, start to finish saved"))
                    },
                    expect: { !$0.alertCenter.items.isEmpty && $0.pendingConfirmation != nil }
                )
            ]
        }

        private static func revealable(_ text: String) -> AlertItem {
            AlertItem(level: .healthy, text: text, actionTitle: "Reveal", action: {}, staysUntilClosed: true)
        }

        private static func raised(_ name: String, _ items: [AlertItem]) -> SceneSpec {
            SceneSpec(
                name: name,
                prepare: { await TableScenes.showTable($0) },
                interact: { stage in
                    items.forEach(stage.model.alertCenter.enqueue)
                },
                expect: { !$0.alertCenter.items.isEmpty }
            )
        }

        private static var license: SceneSpec {
            SceneSpec(
                name: "dialog-license",
                prepare: { stage in stage.model.page = .preferences(.licenses) },
                interact: { stage in
                    let entry = LicenseCatalog.entries[0]
                    stage.model.presentedLicense = LicenseDocument(
                        title: entry.name,
                        licenseName: entry.licenseName,
                        text: String(repeating: "Sample license text for this screen.\n\n", count: 40),
                        projectURL: entry.projectURL
                    )
                },
                expect: { $0.presentedLicense != nil }
            )
        }

        private static var dialogs: [SceneSpec] {
            requests.map { name, request in
                SceneSpec(
                    name: name,
                    prepare: { await TableScenes.showTable($0) },
                    interact: { $0.model.pendingConfirmation = request },
                    expect: { $0.pendingConfirmation?.title == request.title }
                )
            }
        }

        private static var requests: [(String, ConfirmationRequest)] {
            let link = URL(fileURLWithPath: "/").absoluteURL
            let incoming = URL(string: ScreenshotLinks.videoURL) ?? link
            return [
                ("dialog-duplicate-completed", AppModelDialogs.duplicateConfirmation(wasCompleted: true)),
                ("dialog-duplicate-queued", AppModelDialogs.duplicateConfirmation(wasCompleted: false)),
                (
                    "dialog-duplicate-restart",
                    AppModelDialogs.duplicateConfirmation(wasCompleted: false, canRestart: true)
                ),
                ("dialog-reveal-missing", AppModelDialogs.revealMissingConfirmation()),
                ("dialog-log-missing", AppModelDialogs.showLogMissingNotice()),
                ("dialog-incoming-link-busy", AppModelDialogs.incomingLinkBusyConfirmation(url: incoming)),
                ("dialog-incoming-link-failed", AppModelDialogs.incomingLinkSchemeFailureNotice()),
                ("dialog-force-start", AppModelDialogs.forceStartEvictionConfirmation()),
                ("dialog-remove", AppModelDialogs.removeConfirmation(count: 1)),
                ("dialog-remove-many", AppModelDialogs.removeConfirmation(count: 3)),
                ("dialog-delete-waiting", AppModelDialogs.deleteWaitingConfirmation()),
                ("dialog-playlist-cancel-all", AppModelDialogs.playlistCancelAllConfirmation()),
                ("dialog-sort-overwrite", AppModelDialogs.sortOverwriteConfirmation()),
                ("dialog-batch-cancel", AppModelDialogs.batchCancelConfirmation()),
                (
                    "dialog-sign-in-site",
                    AppModelDialogs.signInSiteConfirmation(siteName: SiteNames.display("vimeo.com"))
                ),
                ("dialog-move-to-applications", AppModelDialogs.moveToApplicationsConfirmation()),
                ("dialog-already-in-applications", AppModelDialogs.alreadyInApplicationsNotice()),
                ("dialog-move-failed", AppModelDialogs.moveFailedNotice()),
                ("dialog-relaunch-failed", AppModelDialogs.relaunchFailedNotice()),
                ("dialog-uninstall-failed", AppModelDialogs.uninstallFailedNotice()),
                ("dialog-uninstall-incomplete", AppModelDialogs.uninstallIncompleteNotice()),
                ("dialog-share-failed", AppModelDialogs.shareFailedNotice()),
                ("dialog-uninstall", AppModelDialogs.uninstallConfirmation(unfinished: 3)),
                ("dialog-reset-settings", AppModelDialogs.resetSettingsConfirmation()),
                (
                    "dialog-share-diagnostics",
                    AppModelDialogs.shareDiagnosticsConfirmation(DiagnosticBundle.entries(
                        appLogTail: String(repeating: "x", count: 41000),
                        jobLog: String(repeating: "x", count: 12000),
                        report: "MediaGrabber: 1.0.0"
                    ))
                ),
                ("dialog-license-missing", AppModelDialogs.licenseMissingNotice()),
                ("dialog-quit", QuitCoordinator.quitConfirmation()),
                (
                    "dialog-save-failed",
                    QuitCoordinator.saveFailedConfirmation(["Couldn't save your download list."])
                )
            ]
        }

        private static func banner(_ name: String, state: @escaping @MainActor (Date) -> DummyQueueState) -> SceneSpec {
            SceneSpec(
                name: name,
                prepare: { await TableScenes.showTable($0, state: state($0.now)) },
                expect: { $0.bannerContent != nil }
            )
        }

        // One download that is running, then saved, so the app raises its own "saved" message.
        private static func finishing(in base: DummyQueueState, done: Bool, now: Date) -> DummyQueueState {
            var job = ScreenshotJob(number: 200, title: "Sourdough, start to finish", state: .running)
            job.progress = ScreenshotJob.progress(0.99, of: 184_000_000, speed: 2_400_000, eta: 1)
            if done {
                job.state = .completed
                job.progress = nil
            }
            var state = base
            if state.jobs.isEmpty {
                state.jobs = ScreenshotJobs.mixed(now: now).jobs
            }
            state.jobs.insert(job.snapshot, at: 0)
            return state
        }
    }
#endif
