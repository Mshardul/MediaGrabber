import Foundation

// Where the checkbox, Title and actions sit while the other columns scroll sideways.
enum PinnedColumns {
    private static let leading = 2
    // Kept clear of a wide Title, so the other columns can still be seen.
    static let scrollingStrip: CGFloat = 80

    static func indices(of count: Int) -> [Int] {
        guard count > leading else { return Array(0 ..< max(count, 0)) }
        return Array(0 ..< leading) + [count - 1]
    }

    static func offset(for column: Int, of count: Int, columnRect: NSRect, visible: NSRect) -> CGFloat {
        if column < leading {
            return max(0, visible.minX)
        }
        if column == count - 1 {
            return min(0, visible.maxX - columnRect.maxX)
        }
        return 0
    }

    static func titleWidth(wanted: CGFloat, viewport: CGFloat, otherPinned: CGFloat, minimum: CGFloat) -> CGFloat {
        min(wanted, max(minimum, viewport - otherPinned - scrollingStrip))
    }
}
