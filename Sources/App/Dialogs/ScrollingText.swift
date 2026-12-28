import AppKit
import SwiftUI

// An AppKit text view stays responsive with texts of a few thousand lines.
struct ScrollingText: NSViewRepresentable {
    let text: String
    let color: Color
    let font: NSFont

    func makeNSView(context _: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        scroll.drawsBackground = false
        if let view = scroll.documentView as? NSTextView {
            view.isEditable = false
            view.isSelectable = true
            view.drawsBackground = false
            view.textContainerInset = .zero
        }
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context _: Context) {
        guard let view = scroll.documentView as? NSTextView else { return }
        if view.string != text {
            view.string = text
        }
        view.textColor = NSColor(color)
        view.font = font
    }
}
