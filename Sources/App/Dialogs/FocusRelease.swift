import AppKit
import SwiftUI

// Disabling a view leaves the keyboard where it was, so the window has to give it up.
struct FocusRelease: NSViewRepresentable {
    let isActive: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context _: Context) -> NSView {
        NSView()
    }

    func updateNSView(_ view: NSView, context: Context) {
        if isActive, !context.coordinator.wasActive {
            view.window?.makeFirstResponder(nil)
        }
        context.coordinator.wasActive = isActive
    }

    @MainActor
    final class Coordinator {
        var wasActive = false
    }
}
