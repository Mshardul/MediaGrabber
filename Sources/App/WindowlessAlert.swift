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
        alert.informativeText = [request.message, request.details].compactMap(\.self).joined(separator: "\n\n")
        // The first button takes Return.
        let titles = [request.confirmTitle, request.cancelTitle].compactMap(\.self)
        for title in request.prefersCancel ? titles.reversed() : titles {
            alert.addButton(withTitle: title)
        }
        let tookFirst = alert.runModal() == .alertFirstButtonReturn
        return request.prefersCancel ? !tookFirst : tookFirst
    }
}
