import AppKit
import GrabberKit

@MainActor
enum WindowlessAlert {
    // Nil when a window can show the in-app dialog; a question nobody can see would hang quitting.
    static func ask(_ request: ConfirmationRequest) -> Bool? {
        guard !NSApp.windows.contains(where: { $0.canBecomeMain && $0.isVisible }) else { return nil }
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = request.title
        alert.informativeText = request.message
        alert.addButton(withTitle: request.confirmTitle)
        if let cancelTitle = request.cancelTitle {
            alert.addButton(withTitle: cancelTitle)
        }
        return alert.runModal() == .alertFirstButtonReturn
    }
}
