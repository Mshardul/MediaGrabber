import SwiftUI

struct LogsPane: View {
    @Environment(AppModel.self) private var appModel

    private var logFolderURL: URL {
        appModel.locations.logs
    }

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefPane(.logs) {
            PrefGroup(line: "More detail for troubleshooting.") {
                PrefRow("Log files", icon: .folder) {
                    Button("Show in Finder") {
                        appModel.revealSink.reveal([logFolderURL])
                    }
                    .appButton(.standard)
                }
                PrefRow("Verbose logging", icon: .log) {
                    OnOffSegment("Verbose logging", isOn: $prefs.verboseLogging)
                }
            }
        }
    }
}
