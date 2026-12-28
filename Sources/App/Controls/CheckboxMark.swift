import SwiftUI

struct CheckboxMark: View {
    @Environment(\.theme) private var theme
    let isOn: Bool

    var body: some View {
        let box = RoundedRectangle(cornerRadius: 4)
        ZStack {
            if isOn {
                box.fill(theme.palette.accent2)
                Icon(.check, size: .check, tint: theme.palette.panelSolid)
            } else {
                box.strokeBorder(theme.palette.faint, lineWidth: 1)
            }
        }
        .frame(width: 16, height: 16)
        .accessibilityHidden(true)
    }
}
