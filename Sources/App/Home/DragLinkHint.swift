import SwiftUI

enum DragLinkHint {
    static let message = "You can also drag a link in."
    static let dismissedKey = "mg.dragLinkHintDismissed"
}

struct DragLinkHintView: View {
    @AppStorage(DragLinkHint.dismissedKey) private var dismissed = false
    @Environment(\.theme) private var theme

    var body: some View {
        if !dismissed {
            HStack(spacing: Spacing.s2) {
                Icon(.dragLink, size: .field)
                    .accessibilityHidden(true)
                Text(DragLinkHint.message)
                    .textRole(.small)
                    .foregroundStyle(theme.palette.dim)
                Spacer(minLength: Spacing.s2)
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
}
