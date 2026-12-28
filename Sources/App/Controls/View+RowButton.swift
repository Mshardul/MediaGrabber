import SwiftUI

private struct RowButtonModifier: ViewModifier {
    @Environment(\.theme) private var theme
    let selected: Bool

    func body(content: Content) -> some View {
        content
            .buttonStyle(InteractiveButtonStyle(surface: .listRow, radius: \.chipRadius))
            .background(selected ? theme.palette.panel : .clear, in: RoundedRectangle(cornerRadius: theme.chipRadius))
    }
}

extension View {
    func rowButton(selected: Bool) -> some View {
        modifier(RowButtonModifier(selected: selected))
    }
}
