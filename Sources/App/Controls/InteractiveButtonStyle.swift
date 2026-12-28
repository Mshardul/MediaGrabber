import SwiftUI

struct InteractiveButtonStyle: ButtonStyle {
    let surface: InteractionSurface
    let radius: KeyPath<Theme, CGFloat>
    var edgeTint: Color?

    func makeBody(configuration: Configuration) -> some View {
        TrackedLabel(configuration: configuration, surface: surface, radius: radius, edgeTint: edgeTint)
    }

    private struct TrackedLabel: View {
        @Environment(\.theme) private var theme
        let configuration: Configuration
        let surface: InteractionSurface
        let radius: KeyPath<Theme, CGFloat>
        let edgeTint: Color?

        var body: some View {
            configuration.label
                .contentShape(Rectangle())
                .interactive(
                    surface,
                    cornerRadius: theme[keyPath: radius],
                    isPressed: configuration.isPressed,
                    edgeTint: edgeTint
                )
        }
    }
}
