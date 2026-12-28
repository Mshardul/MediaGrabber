import GrabberKit
import SwiftUI

struct LicensesPane: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    var body: some View {
        PrefPane(.licenses) {
            PrefGroup(line: LicenseCatalog.appLicenseLine) {
                PrefRow("MediaGrabber", icon: .log) {
                    Text("MIT")
                        .textRole(.small)
                        .foregroundStyle(theme.palette.dim)
                }
                ForEach(LicenseCatalog.entries, id: \.id) { entry in
                    PrefRow(entry.name, icon: .log) {
                        Button("Read \(entry.licenseName)") {
                            appModel.openLicenseText(id: entry.id)
                        }
                        .appButton(.standard)
                    }
                    .help(entry.summary)
                }
            }
        }
    }
}
