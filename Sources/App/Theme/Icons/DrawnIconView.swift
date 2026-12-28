import SwiftUI

struct DrawnIconView: View {
    let drawing: IconDrawing
    let palette: IconPalette
    let size: CGFloat

    static let glowMargin: CGFloat = glowRadius * 2
    private static let glowRadius: CGFloat = 3

    var body: some View {
        let scale = size / IconDrawing.grid
        ZStack {
            ForEach(drawing.layers.indices, id: \.self) { index in
                layerView(drawing.layers[index], scale: scale)
            }
        }
        .frame(width: size, height: size)
        .shadow(color: palette.glow ?? .clear, radius: palette.glow == nil ? 0 : Self.glowRadius)
        .accessibilityHidden(true)
    }

    private func layerView(_ layer: IconLayer, scale: CGFloat) -> some View {
        let shape = layer.path.applying(CGAffineTransform(scaleX: scale, y: scale))
        let style = layer.style
        return ZStack {
            if let fill = style.fill {
                shape.fill(palette.color(fill.tone).opacity(fill.opacity), style: FillStyle(eoFill: style.evenOdd))
            }
            if let stroke = style.stroke {
                shape.stroke(
                    palette.color(stroke.tone).opacity(stroke.opacity),
                    style: StrokeStyle(lineWidth: style.strokeWidth * scale, lineCap: .round, lineJoin: .round)
                )
            }
        }
    }
}
