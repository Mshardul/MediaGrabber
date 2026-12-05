import AppKit
import Foundation

protocol SharePresenting {
    @MainActor func share(data: Data, filename: String)
}

struct SharePresenter: SharePresenting {
    @MainActor
    func share(data: Data, filename: String) {
        guard let contentView = NSApp.keyWindow?.contentView else { return }
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: tempURL)
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't share the diagnostics"
            alert.informativeText = "MediaGrabber couldn't create the file to share. Try again."
            alert.alertStyle = .warning
            alert.addButton(withTitle: "OK")
            alert.runModal()
            return
        }
        let picker = NSSharingServicePicker(items: [tempURL])
        picker.show(relativeTo: contentView.bounds, of: contentView, preferredEdge: .minY)
    }
}
