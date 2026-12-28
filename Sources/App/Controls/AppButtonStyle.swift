import SwiftUI

enum ButtonLook {
    case main, standard, destructive, text
}

enum ButtonHeight {
    case large, standard, compact

    var points: CGFloat {
        switch self {
        case .large: ControlSize.largeHeight
        case .standard: ControlSize.standardHeight
        case .compact: ControlSize.compactHeight
        }
    }
}

enum ButtonWidth {
    case wide, compact, hug, fill, square

    func points(height: ButtonHeight) -> CGFloat? {
        switch self {
        case .wide: ControlSize.wideWidth
        case .compact: ControlSize.compactWidth
        case .square: height.points
        case .hug, .fill: nil
        }
    }
}

struct AppButtonStyle: ButtonStyle {
    let look: ButtonLook
    let height: ButtonHeight
    let width: ButtonWidth?

    func makeBody(configuration: Configuration) -> some View {
        StyledLabel(configuration: configuration, style: self)
    }

    private struct StyledLabel: View {
        @Environment(\.theme) private var theme
        @Environment(\.defaultButtonWidth) private var contextWidth
        let configuration: Configuration
        let style: AppButtonStyle

        private var isText: Bool {
            style.look == .text
        }

        var body: some View {
            let width = style.width ?? contextWidth
            let shape = RoundedRectangle(cornerRadius: theme.controlRadius)
            configuration.label
                .textRole(style.height == .large ? .largeButton : .button)
                .foregroundStyle(labelColor)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.horizontal, isText ? Spacing.s1 : Spacing.s2)
                .frame(width: isText ? nil : width.points(height: style.height))
                .frame(maxWidth: width == .fill ? .infinity : nil)
                .frame(height: style.height.points)
                .background(fill, in: shape)
                .overlay(shape.stroke(
                    style.look == .standard ? theme.palette.stroke : .clear,
                    lineWidth: theme.hairlineWidth
                ))
                .contentShape(Rectangle())
                .interactive(
                    isText ? .link : .control,
                    cornerRadius: theme.controlRadius,
                    isPressed: configuration.isPressed
                )
        }

        private var labelColor: Color {
            switch style.look {
            case .main: theme.palette.onAccent
            case .standard: theme.palette.text
            case .destructive: theme.palette.onDanger
            case .text: theme.palette.accentInk
            }
        }

        private var fill: AnyShapeStyle {
            switch style.look {
            case .main:
                AnyShapeStyle(LinearGradient(
                    colors: [theme.palette.goFillStart, theme.palette.goFillEnd],
                    startPoint: .leading,
                    endPoint: .trailing
                ))
            case .standard: AnyShapeStyle(theme.palette.panel)
            case .destructive: AnyShapeStyle(theme.palette.dangerFill)
            case .text: AnyShapeStyle(Color.clear)
            }
        }
    }
}
