import SwiftUI

private struct TextRoleModifier: ViewModifier {
    @Environment(\.theme) private var theme
    let role: TypeRole

    func body(content: Content) -> some View {
        let style = theme.style(role)
        content
            .font(theme.font(role))
            .tracking(style.tracking)
            .textCase(style.uppercase ? .uppercase : nil)
            .lineSpacing(style.lineSpacing)
    }
}

extension View {
    func textRole(_ role: TypeRole) -> some View {
        modifier(TextRoleModifier(role: role))
    }
}
