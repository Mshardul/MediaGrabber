import SwiftUI

extension View {
    func chipButton() -> some View {
        buttonStyle(InteractiveButtonStyle(surface: .control, radius: \.chipRadius))
    }

    func pillButton() -> some View {
        buttonStyle(InteractiveButtonStyle(surface: .control, radius: \.pillRadius))
    }

    func controlButton() -> some View {
        buttonStyle(InteractiveButtonStyle(surface: .control, radius: \.controlRadius))
    }
}
