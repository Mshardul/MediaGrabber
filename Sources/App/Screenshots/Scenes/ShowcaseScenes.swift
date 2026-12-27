#if DEBUG
    import Foundation
    import GrabberKit

    // The app at its best for the README: settings as a new user has them, and downloads that all go well.
    @MainActor
    enum ShowcaseScenes {
        // Wide enough for every default column, and about the shape of the README's text width.
        private static let windowSize = CGSize(width: 1180, height: 760)

        static let all: [SceneSpec] = [home, table, preferences]

        private static var home: SceneSpec {
            SceneSpec(
                name: "showcase-home",
                prepare: { await showDownloads($0) },
                interact: { await HomeScenes.showVideo(ScreenshotLinks.multiAudioVideo, on: $0) },
                size: windowSize,
                expect: { $0.resolvedVideo != nil }
            )
        }

        private static var table: SceneSpec {
            SceneSpec(
                name: "showcase-table",
                prepare: { await showDownloads($0) },
                size: windowSize,
                expect: { !$0.rowStore.visibleItems.isEmpty }
            )
        }

        private static var preferences: SceneSpec {
            SceneSpec(
                name: "showcase-preferences",
                prepare: { stage in
                    useNewUserSettings(stage.model.prefs)
                    stage.model.page = .preferences(.downloads)
                },
                size: windowSize,
                expect: { $0.page == .preferences(.downloads) }
            )
        }

        private static func showDownloads(_ stage: ScreenshotStage) async {
            useNewUserSettings(stage.model.prefs)
            await TableScenes.showTable(stage, state: ScreenshotJobs.showcase())
        }

        private static func useNewUserSettings(_ prefs: Preferences) {
            let theme = prefs.theme
            let palette = prefs.palette
            prefs.resetToDefaults()
            // The temporary home's own folder has an unreadable path.
            prefs.defaultDownloadFolder = ScreenshotJob.downloads
            prefs.theme = theme
            prefs.palette = palette
        }
    }
#endif
