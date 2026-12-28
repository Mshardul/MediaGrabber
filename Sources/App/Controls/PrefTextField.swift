import SwiftUI

struct PrefTextField: View {
    @Environment(\.theme) private var theme
    @Binding var text: String
    var placeholder = ""
    let role: TypeRole
    var focusesOnAppear = false
    var suffix: String?
    var isInvalid = false
    @FocusState private var isEditing: Bool

    var body: some View {
        HStack(spacing: 0) {
            TextField(placeholder, text: $text)
                .focused($isEditing)
                .textFieldStyle(.plain)
                .textRole(role)
                .foregroundStyle(theme.palette.text)
                .padding(.horizontal, Spacing.s2)
            if let suffix {
                Text(suffix)
                    .textRole(role)
                    .foregroundStyle(theme.palette.dim)
                    .padding(.horizontal, Spacing.s2)
                    .frame(maxHeight: .infinity)
                    .background(theme.palette.panelHi)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(theme.palette.stroke).frame(width: theme.hairlineWidth)
                    }
            }
        }
        .frame(height: ControlSize.standardHeight)
        .background(theme.palette.panel)
        .clipShape(shape)
        .overlay(shape.stroke(
            isInvalid ? theme.palette.dangerInk : theme.palette.stroke,
            lineWidth: theme.hairlineWidth
        ))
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
