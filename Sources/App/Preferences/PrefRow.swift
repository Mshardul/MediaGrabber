import SwiftUI

enum PrefLayout {
    static let rowHeight: CGFloat = 52
    static let controlWidth: CGFloat = 240
    static let tileSize: CGFloat = 30
}

struct PrefRow<Control: View>: View {
    @Environment(\.theme) private var theme

    private let label: String
    private let icon: IconKind
    private let control: () -> Control

    init(_ label: String, icon: IconKind, @ViewBuilder control: @escaping () -> Control) {
        self.label = label
        self.icon = icon
        self.control = control
    }

    var body: some View {
        HStack(spacing: Spacing.s4) {
            Icon(icon, size: .mark)
                .frame(width: PrefLayout.tileSize, height: PrefLayout.tileSize)
                .background(theme.palette.panelHi, in: RoundedRectangle(cornerRadius: theme.chipRadius))
            Text(label)
                .textRole(.bodyStrong)
                .foregroundStyle(theme.palette.text)
                .lineLimit(1)
            Spacer(minLength: 0)
            control()
                .environment(\.defaultButtonWidth, .fill)
                .frame(width: PrefLayout.controlWidth, alignment: .trailing)
        }
        .padding(.horizontal, Spacing.s4)
        .frame(height: PrefLayout.rowHeight)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.palette.hair).frame(height: theme.hairlineWidth)
        }
    }
}
