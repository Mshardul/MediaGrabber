import SwiftUI

struct SkinnedStepper: View {
    @Environment(\.theme) private var theme
    private let text: String
    private let canDecrement: Bool
    private let canIncrement: Bool
    private let decrement: () -> Void
    private let increment: () -> Void

    init(
        text: String,
        canDecrement: Bool = true,
        canIncrement: Bool = true,
        decrement: @escaping () -> Void,
        increment: @escaping () -> Void
    ) {
        self.text = text
        self.canDecrement = canDecrement
        self.canIncrement = canIncrement
        self.decrement = decrement
        self.increment = increment
    }

    init(value: Binding<Int>, in range: ClosedRange<Int>) {
        self.init(
            text: "\(value.wrappedValue)",
            canDecrement: value.wrappedValue > range.lowerBound,
            canIncrement: value.wrappedValue < range.upperBound,
            decrement: { value.wrappedValue -= 1 },
            increment: { value.wrappedValue += 1 }
        )
    }

    var body: some View {
        HStack(spacing: 0) {
            stepperButton("−", canDecrement, action: decrement)
            Text(text)
                .font(theme.monoFont(12, .medium))
                .foregroundStyle(theme.palette.text)
                .frame(maxWidth: .infinity)
            stepperButton("+", canIncrement, action: increment)
        }
        .padding(.horizontal, 2)
        .frame(height: ControlSize.standardHeight)
        .background(theme.palette.panel, in: RoundedRectangle(cornerRadius: theme.controlRadius))
        .overlay(
            RoundedRectangle(cornerRadius: theme.controlRadius)
                .stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth)
        )
    }

    private func stepperButton(
        _ title: String,
        _ enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(theme.bodyFont(13, .semibold))
                .foregroundStyle(enabled ? theme.palette.text : theme.palette.faint)
                .frame(width: ControlSize.compactHeight, height: ControlSize.compactHeight)
                .background(
                    RoundedRectangle(cornerRadius: theme.controlRadius)
                        .fill(enabled ?
                            (pressing ? theme.palette.accent
                                .opacity(0.15) : (hovering ? theme.palette.panelHi : .clear)) : .clear)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: theme.controlRadius)
                        .stroke(
                            focused && enabled ? theme.palette.accent : .clear,
                            lineWidth: theme.hairlineWidth
                        )
                )
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .focusable()
        .focused($focused)
        .onPointerHover { hovering = $0 && enabled }
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in pressing = enabled }
                .onEnded { _ in pressing = false }
        )
    }

    @State private var hovering = false
    @State private var pressing = false
    @FocusState private var focused: Bool
}
