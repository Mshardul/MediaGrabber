import SwiftUI

private struct ClosesWhenDisabled: ViewModifier {
    @Environment(\.isEnabled) private var isEnabled
    @Binding var isPresented: Bool

    func body(content: Content) -> some View {
        content.onChange(of: isEnabled) { _, enabled in
            if !enabled {
                isPresented = false
            }
        }
    }
}

extension View {
    // A popover is its own window, so it would stay open over a dialog that locks its anchor.
    func closesWhenDisabled(_ isPresented: Binding<Bool>) -> some View {
        modifier(ClosesWhenDisabled(isPresented: isPresented))
    }
}
