import GrabberKit
import SwiftUI

struct UpdatesPane: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefPane(.updates) {
            PrefGroup(
                line: appModel.canReplaceItself
                    ? "Looks for a newer MediaGrabber release once a day."
                    : InstallLocation.updateBlockedMessage
            ) {
                PrefRow("Check for app updates automatically", icon: .restart) {
                    OnOffSegment("Check for app updates automatically", isOn: $prefs.autoCheckAppUpdates)
                        .disabled(!appModel.canReplaceItself)
                        .onChange(of: prefs.autoCheckAppUpdates) { _, enabled in
                            appModel.setAutomaticUpdateChecks(enabled)
                        }
                }
            }
        }
    }
}
