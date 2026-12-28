import SwiftUI

private struct InteractiveModifier: ViewModifier {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.isFocused) private var isFocused
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false

    let surface: InteractionSurface
    let cornerRadius: CGFloat
    let isPressed: Bool
    let holdsFocus: Bool
    let edgeTint: Color?

    func body(content: Content) -> some View {
        let state = InteractionState(
            hovered: hovering,
            pressed: isPressed,
            focused: isFocused || holdsFocus,
            enabled: isEnabled
        )
        let look = InteractionLook.resolve(theme.kind, surface, state)
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        content
            .underline(look.underline)
            .overlay(shape.fill(theme.palette.text.opacity(look.washOpacity)).allowsHitTesting(false))
            .overlay(shape.stroke(look.edge ? edgeColor : .clear, lineWidth: 1).allowsHitTesting(false))
            .overlay(shape.inset(by: 1.5).stroke(look.innerEdge ? innerColor : .clear, lineWidth: 1)
                .allowsHitTesting(false))
            .overlay(ring(look).allowsHitTesting(false))
            .shadow(color: shadowColor(look), radius: look.glowRadius / 2, x: look.hardShadow, y: look.hardShadow)
            .offset(x: -look.lift, y: -look.lift)
            .opacity(look.opacity)
            .onPointerHover { hovering = $0 }
            .animation(reduceMotion ? nil : Theme.transitionEase, value: state)
    }

    // A control with its own edge colour keeps it under the pointer.
    private var edgeColor: Color {
        edgeTint ?? theme.palette.accent
    }

    private var innerColor: Color {
        theme.kind == .aurora ? theme.palette.accent.opacity(0.6) : theme.palette.text
    }

    private func shadowColor(_ look: InteractionLook) -> Color {
        if look.hardShadow > 0 {
            return theme.palette.text
        }
        return look.glowRadius > 0 ? edgeColor.opacity(0.45) : .clear
    }

    private func ring(_ look: InteractionLook) -> some View {
        let inset = look.ringOffset == 0 ? look.ringWidth / 2 : -(look.ringOffset + look.ringWidth / 2)
        let color = theme.kind == .aurora ? theme.palette.accent2 : theme.palette.text
        return RoundedRectangle(cornerRadius: cornerRadius + max(0, look.ringOffset))
            .stroke(look.ringWidth > 0 ? color : .clear, lineWidth: look.ringWidth)
            .padding(inset)
            .shadow(color: look.ringGlow > 0 ? color.opacity(0.5) : .clear, radius: look.ringGlow / 2)
    }
}

extension View {
    // A wrapper does not see focus on a field inside it, so the field passes its own in.
    func interactive(
        _ surface: InteractionSurface,
        cornerRadius: CGFloat,
        isPressed: Bool = false,
        holdsFocus: Bool = false,
        edgeTint: Color? = nil
    ) -> some View {
        modifier(InteractiveModifier(
            surface: surface,
            cornerRadius: cornerRadius,
            isPressed: isPressed,
            holdsFocus: holdsFocus,
            edgeTint: edgeTint
        ))
    }
}
