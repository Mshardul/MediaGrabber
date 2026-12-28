import SwiftUI

struct PrefTextField: View {
    @Environment(\.theme) private var theme
    @Binding var text: String
    var placeholder = ""
    let role: TypeRole
    var focusesOnAppear = false
    @FocusState private var isEditing: Bool

    var body: some View {
        TextField(placeholder, text: $text)
            .focused($isEditing)
            .textFieldStyle(.plain)
            .textRole(role)
            .foregroundStyle(theme.palette.text)
            .padding(.horizontal, Spacing.s2)
            .frame(height: ControlSize.standardHeight)
            .background(theme.palette.panel, in: shape)
            .overlay(shape.stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
            .interactive(.control, cornerRadius: theme.controlRadius, holdsFocus: isEditing)
            .onAppear {
                if focusesOnAppear {
                    isEditing = true
                }
            }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: theme.controlRadius)
    }
}
