import SwiftUI

struct SkinnedToggle: View {
    @Environment(\.theme) private var theme
    @Binding private var isOn: Bool
    private let label: String?

    init(_ label: String? = nil, isOn: Binding<Bool>) {
        self.label = label
        _isOn = isOn
    }

    var body: some View {
        HStack(spacing: Spacing.s2) {
            if let label {
                Text(label)
                    .textRole(.small)
                    .foregroundStyle(theme.palette.text)
            }
            Button {
                isOn.toggle()
            } label: {
                ZStack(alignment: isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(isOn ? theme.palette.accent : theme.palette.toggleOffTrack)
                        .overlay(Capsule().stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth))
                    Circle()
                        .fill(isOn ? theme.palette.panelSolid : theme.palette.toggleOffKnob)
                        .padding(2)
                }
                .frame(width: 34, height: 20)
            }
            .buttonStyle(InteractiveButtonStyle(surface: .control, radius: \.pillRadius))
            .accessibilityLabel(label ?? "")
            .accessibilityAddTraits(isOn ? .isSelected : [])
        }
    }
}
