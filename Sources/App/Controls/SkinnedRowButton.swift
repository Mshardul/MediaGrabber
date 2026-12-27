import SwiftUI

struct SkinnedRowButton: View {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    private let title: String
    private let destructive: Bool
    private let action: () -> Void

    init(_ title: String, destructive: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.destructive = destructive
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(theme.bodyFont(12, .medium))
                .foregroundStyle(destructive ? theme.palette.danger : theme.palette.text)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, Spacing.s2)
                .frame(maxWidth: .infinity)
                .frame(height: ControlSize.standardHeight)
                .background(theme.palette.panel, in: shape)
                .overlay(shape.stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.45)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.controlRadius)
    }
}
