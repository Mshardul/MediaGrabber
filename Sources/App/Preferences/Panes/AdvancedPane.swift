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
                PrefRow("App data", icon: .folder) {
                    Button("Show in Finder") {
                        appModel.revealSink.reveal([appDataURL])
                    }
                    .appButton(.standard)
                }
            }
            PrefGroup("Reset", line: "These don't touch your downloaded files.") {
                PrefRow("Reset columns", icon: .columns) {
                    Button("Reset columns") {
                        appModel.columnConfig = .default
                    }
                    .appButton(.standard)
                }
                PrefRow("Reset settings", icon: .restart) {
                    Button("Reset settings\u{2026}") {
                        confirmReset()
                    }
                    .appButton(.destructive)
                }
            }
            PrefGroup(
                "Remove",
                line: "Removes MediaGrabber and everything it saved. Your downloaded files stay where they are."
            ) {
                PrefRow("Uninstall MediaGrabber", icon: .trash) {
                    Button("Uninstall\u{2026}") {
                        Task { await appModel.uninstall() }
                    }
                    .appButton(.destructive)
                }
            }
        }
    }

    private func confirmReset() {
        Task {
            let confirmed = await appModel.confirm(AppModelDialogs.resetSettingsConfirmation())
            if confirmed {
                await appModel.resetAllSettings()
            }
        }
    }
}
