import CoreGraphics

enum DialogWidth {
    static func points(forWindowWidth width: CGFloat) -> CGFloat {
        if width < 960 {
            420
        } else if width < 1440 {
            460
        } else {
            520
        }
    }
}
