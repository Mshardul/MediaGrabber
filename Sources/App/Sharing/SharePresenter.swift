import AppKit
import Foundation

protocol SharePresenting {
    @MainActor func share(data: Data, filename: String, onFailure: @MainActor (any Error) -> Void)
}

struct SharePresenter: SharePresenting {
    struct NoWindow: LocalizedError {
        var errorDescription: String? {
            "There is no window to share from."
        }
    }

    var contentView: @MainActor () -> NSView? = { NSApp.keyWindow?.contentView }

    @MainActor
    func share(data: Data, filename: String, onFailure: @MainActor (any Error) -> Void) {
        guard let anchor = contentView() else {
            onFailure(NoWindow())
            return
        }
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try data.write(to: tempURL)
        } catch {
            onFailure(error)
            return
        }
        let picker = NSSharingServicePicker(items: [tempURL])
        picker.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
    }
}
