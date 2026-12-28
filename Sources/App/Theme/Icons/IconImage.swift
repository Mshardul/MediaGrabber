import AppKit
import GrabberKit
import SwiftUI

@MainActor
enum IconImage {
    private struct Key: Hashable {
        let name: IconKind
        let theme: ThemeKind
        let palette: IconPalette
        let size: CGFloat
    }

    private static var cache: [Key: NSImage] = [:]

    static func make(_ name: IconKind, theme: Theme, size: IconSize, tint: Color? = nil) -> NSImage? {
        let palette = IconPalette(theme: theme, variant: tint.map(IconPalette.Variant.tint) ?? name.variant)
        return make(name, palette: palette, theme: theme, size: size.rawValue)
    }

    static func make(_ name: IconKind, palette: IconPalette, theme: Theme, size: CGFloat) -> NSImage? {
        let key = Key(name: name, theme: theme.kind, palette: palette, size: size)
        if let cached = cache[key] {
            return cached
        }
        guard let drawing = IconLibrary.drawing(name, theme: theme.kind) else { return nil }
        let icon = DrawnIconView(drawing: drawing, palette: palette, size: size)
        let renderer = ImageRenderer(content: icon.padding(DrawnIconView.glowMargin))
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        guard let image = renderer.nsImage else {
            IconLibrary.log.error("Icon \(name.rawValue, privacy: .public) could not be rendered to an image")
            return nil
        }
        // The margin holds the glow; layout and drawing still go by the icon's own square.
        image.alignmentRect = NSRect(origin: .zero, size: image.size)
            .insetBy(dx: DrawnIconView.glowMargin, dy: DrawnIconView.glowMargin)
        cache[key] = image
        return image
    }
}
