import AppKit
import SwiftUI

extension NSColor {
    static func palette(_ color: Color) -> NSColor {
        let resolved = color.resolve(in: EnvironmentValues())
        return NSColor(
            srgbRed: CGFloat(resolved.red),
            green: CGFloat(resolved.green),
            blue: CGFloat(resolved.blue),
            alpha: CGFloat(resolved.opacity)
        )
    }
}
