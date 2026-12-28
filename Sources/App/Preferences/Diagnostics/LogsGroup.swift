import SwiftUI

struct LogsGroup: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefGroup("Logs", line: "More detail for troubleshooting.") {
            PrefRow("Log files", icon: .folder) {
                Button("Show in Finder") {
                    appModel.revealSink.reveal([appModel.locations.logs])
                }
                .appButton(.standard)
            }
            PrefRow("Verbose logging", icon: .log) {
                OnOffSegment("Verbose logging", isOn: $prefs.verboseLogging)
            }
        }
    }
}
