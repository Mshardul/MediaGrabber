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
                Image(systemName: "hand.draw")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.palette.faint)
                    .accessibilityHidden(true)
                Text(DragLinkHint.message)
                    .font(theme.bodyFont(12, .regular))
                    .foregroundStyle(theme.palette.dim)
                Spacer(minLength: Spacing.s2)
                Button {
                    dismissed = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(theme.palette.faint)
                        .frame(width: 20, height: 20)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss")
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
