import GrabberKit
import SwiftUI

struct UpdatesPane: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    var body: some View {
        @Bindable var prefs = appModel.prefs
        return PrefPane(.updates) {
            PrefGroup("Version", line: appModel.canReplaceItself ? nil : InstallLocation.updateBlockedMessage) {
                PrefRow("MediaGrabber", icon: .restart) {
                    versionControl
                }
            }
            PrefGroup("Automatic updates", line: automaticLine) {
                PrefRow("Check for updates automatically", icon: .restart) {
                    OnOffSegment("Check for updates automatically", isOn: $prefs.autoCheckAppUpdates)
                        .disabled(!appModel.canReplaceItself)
                        .onChange(of: prefs.autoCheckAppUpdates) { _, enabled in
                            appModel.setAutomaticUpdateChecks(enabled)
                        }
                }
            }
        }
    }

    private var automaticLine: String? {
        appModel.canReplaceItself ? "Looks for a newer MediaGrabber release when it opens and once a day." : nil
    }

    private var versionControl: some View {
        let row = UpdateRow.make(current: appModel.appVersion, found: appModel.availableUpdateVersion)
        let shape = RoundedRectangle(cornerRadius: theme.controlRadius)
        return HStack(spacing: Spacing.s2) {
            Text(row.versionText)
                .textRole(.data)
                .foregroundStyle(theme.palette.dim)
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(row.buttonTitle) { appModel.checkForUpdates() }
                .appButton(row.hasUpdate ? .main : .standard, height: .compact, width: .compact)
                .disabled(!appModel.canReplaceItself)
        }
        .padding(.leading, Spacing.s2)
        .padding(.trailing, 2)
        .frame(height: ControlSize.standardHeight)
        .background(theme.palette.panel, in: shape)
        .overlay(shape.stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
    }
}
