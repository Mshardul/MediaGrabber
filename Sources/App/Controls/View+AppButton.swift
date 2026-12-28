import SwiftUI

extension EnvironmentValues {
    @Entry var defaultButtonWidth = ButtonWidth.wide
}

extension View {
    // Nil takes the width of the surroundings.
    func appButton(_ look: ButtonLook, height: ButtonHeight = .standard, width: ButtonWidth? = nil) -> some View {
        buttonStyle(AppButtonStyle(look: look, height: height, width: width))
    }
}
