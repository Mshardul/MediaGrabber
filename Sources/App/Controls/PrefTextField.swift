import SwiftUI

struct PrefTextField: View {
    @Environment(\.theme) private var theme
    @Binding var text: String
    var placeholder = ""
    let font: Font

    var body: some View {
        TextField(placeholder, text: $text)
            .textFieldStyle(.plain)
            .font(font)
            .foregroundStyle(theme.palette.text)
            .padding(.horizontal, Spacing.s2)
            .frame(height: ControlSize.standardHeight)
            .background(theme.palette.panel, in: shape)
            .overlay(shape.stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.controlRadius)
    }
}
