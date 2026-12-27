import SwiftUI

struct SkinnedPrimaryButton: View {
    // The one width of a button that shares a row with other controls.
    static let compactWidth: CGFloat = 144

    @Environment(\.theme) private var theme
    private let title: String
    private let enabled: Bool
    private let height: CGFloat
    private let action: () -> Void
    @State private var hovering = false

    init(_ title: String, enabled: Bool = true, height: CGFloat = 44, action: @escaping () -> Void) {
        self.title = title
        self.enabled = enabled
        self.height = height
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(theme.bodyFont(13, .semibold))
                .foregroundStyle(theme.palette.onAccent)
                .frame(maxWidth: .infinity)
                .frame(height: height)
                .background(
                    LinearGradient(
                        colors: gradientColors,
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: theme.controlRadius)
                )
                .opacity(hovering && enabled ? 0.85 : 1)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .onPointerHover { hovering = $0 }
    }

    private var gradientColors: [Color] {
        if enabled {
            [theme.palette.goFillStart, theme.palette.goFillEnd]
        } else {
            [
                theme.palette.goFillStart.opacity(0.5),
                theme.palette.goFillEnd.opacity(0.5)
            ]
        }
    }
}
