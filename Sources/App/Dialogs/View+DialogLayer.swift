import SwiftUI

extension View {
    // Layers stack: one applied further out sits above this one and locks it too.
    func dialogLayer(isPresented: Bool, @ViewBuilder dialog: () -> some View) -> some View {
        disabled(isPresented)
            .accessibilityHidden(isPresented)
            .background { FocusRelease(isActive: isPresented) }
            .overlay {
                if isPresented {
                    dialog()
                }
            }
    }
}
