import SwiftUI

struct ShareExtensionTipView: View {
    @AppStorage("mg.shareExtensionTipDismissed") private var dismissed = false
    @Environment(\.theme) private var theme
    let openURLSink: OpenURLSink

    var body: some View {
        if !dismissed {
            HStack(spacing: Spacing.s3) {
                Icon(.share, size: .field)
                    .accessibilityHidden(true)
                Text("Grab links from the Share menu of any app: turn on MediaGrabber in System Settings → Extensions.")
                    .textRole(.small)
                    .foregroundStyle(theme.palette.dim)
                    .lineLimit(2)
                    .truncationMode(.tail)
                Spacer(minLength: Spacing.s3)
                Button("Open Settings") { openSettingsPane() }
                    .appButton(.text, height: .compact)
                Button {
                    dismissed = true
                } label: {
                    Icon(.close, size: .field)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .chipButton()
                .accessibilityLabel("Dismiss")
                .help("Dismiss")
            }
            .padding(.horizontal, Spacing.s3)
            .padding(.vertical, Spacing.s2)
            .background(
                theme.palette.panel.opacity(0.6),
                in: RoundedRectangle(cornerRadius: theme.controlRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: theme.controlRadius)
                    .stroke(theme.palette.hair, lineWidth: theme.hairlineWidth)
            )
        }
    }

    private func openSettingsPane() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.ExtensionsPreferences") {
            openURLSink.open(url)
        }
    }
}
