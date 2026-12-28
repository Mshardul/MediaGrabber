import SwiftUI

extension View {
    func chipButton() -> some View {
        buttonStyle(InteractiveButtonStyle(surface: .control, radius: \.chipRadius))
    }

    func pillButton(edgeTint: Color? = nil) -> some View {
        buttonStyle(InteractiveButtonStyle(surface: .control, radius: \.pillRadius, edgeTint: edgeTint))
    }

    func checkboxButton() -> some View {
        buttonStyle(InteractiveButtonStyle(surface: .checkbox, radius: \.controlRadius))
    }

    func controlButton() -> some View {
        buttonStyle(InteractiveButtonStyle(surface: .control, radius: \.controlRadius))
    }
}
