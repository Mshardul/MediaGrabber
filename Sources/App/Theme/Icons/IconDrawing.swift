import SwiftUI

struct IconLayer {
    let path: Path
    let style: IconLayerStyle
}

struct IconDrawing {
    static let grid: CGFloat = 24

    let layers: [IconLayer]
}
