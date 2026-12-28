import GrabberKit
import SwiftUI

struct LicensesPane: View {
    @Environment(AppModel.self) private var appModel

    var body: some View {
        PrefPane(.licenses) {
            PrefGroup {
                ForEach(LicenseCatalog.entries, id: \.id) { entry in
                    PrefRow(entry.name, icon: .log) {
                        Button("Read \(entry.licenseName)") {
                            Task { await appModel.openLicense(id: entry.id) }
                        }
                        .appButton(.standard)
                    }
                    .help(entry.summary)
                }
            }
        }
    }
}
