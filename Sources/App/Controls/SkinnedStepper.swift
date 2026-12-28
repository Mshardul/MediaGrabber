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
            stepperButton(.minus, "Fewer", canDecrement, action: decrement)
            Text(text)
                .textRole(.data)
                .foregroundStyle(theme.palette.text)
                .frame(maxWidth: .infinity)
            stepperButton(.plus, "More", canIncrement, action: increment)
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
        _ icon: IconKind,
        _ label: String,
        _ enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Icon(icon, size: .field)
                .frame(width: ControlSize.compactHeight, height: ControlSize.compactHeight)
        }
        .controlButton()
        .disabled(!enabled)
        .accessibilityLabel(label)
        .help(label)
    }
}
