import AppKit
import GrabberKit
import SwiftUI

@MainActor
enum IconImage {
    private struct Key: Hashable {
        let name: DrawnIconName
        let theme: ThemeKind
        let palette: IconPalette
        let size: CGFloat
    }

    private static var cache: [Key: NSImage] = [:]

    static func make(_ name: DrawnIconName, palette: IconPalette, theme: Theme, size: CGFloat) -> NSImage? {
        let key = Key(name: name, theme: theme.kind, palette: palette, size: size)
        if let cached = cache[key] {
            return cached
        }
        guard let drawing = IconLibrary.drawing(name, theme: theme.kind) else { return nil }
        let renderer = ImageRenderer(content: DrawnIconView(drawing: drawing, palette: palette, size: size))
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        guard let image = renderer.nsImage else {
            IconLibrary.log.error("Icon \(name.rawValue, privacy: .public) could not be rendered to an image")
            return nil
        }
        cache[key] = image
        return image
    }
}
