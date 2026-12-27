import GrabberKit
import SwiftUI

struct AdvancedPane: View {
    @Environment(AppModel.self) private var appModel

    private var appDataURL: URL {
        appModel.locations.applicationSupport
    }

    var body: some View {
        PrefPane(.advanced) {
            PrefGroup("App data") {
                PrefRow("App data") {
                    SkinnedRowButton("Show in Finder") {
                        appModel.revealSink.reveal([appDataURL])
                    }
                }
            }
            PrefGroup("Reset", line: "These don't touch your downloaded files.") {
                PrefRow("Reset columns") {
                    SkinnedRowButton("Reset columns") {
                        appModel.columnConfig = .default
                    }
                }
                PrefRow("Reset settings") {
                    SkinnedRowButton("Reset settings\u{2026}", destructive: true) {
                        confirmReset()
                    }
                }
            }
            PrefGroup(
                "Remove",
                line: "Removes MediaGrabber and everything it saved. Your downloaded files stay where they are."
            ) {
                PrefRow("Uninstall MediaGrabber") {
                    SkinnedRowButton("Uninstall\u{2026}", destructive: true) {
                        Task { await appModel.uninstall() }
                    }
                }
            }
        }
    }

    private func confirmReset() {
        Task {
            let confirmed = await appModel.confirm(AppModelDialogs.resetSettingsConfirmation())
            if confirmed {
                appModel.resetAllSettings()
            }
        }
    }
}
