import SwiftUI

enum PrefLayout {
    static let rowHeight: CGFloat = 52
    static let controlWidth: CGFloat = 240
}

struct PrefRow<Control: View>: View {
    @Environment(\.theme) private var theme

    private let label: String
    private let control: () -> Control

    init(_ label: String, @ViewBuilder control: @escaping () -> Control) {
        self.label = label
        self.control = control
    }

    var body: some View {
        HStack(spacing: Spacing.s4) {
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
