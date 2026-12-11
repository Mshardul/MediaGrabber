import CoreGraphics
import SwiftUI

struct ArcSegments {
    let from: CGPoint
    let to: CGPoint
    let radii: CGSize
    let rotation: CGFloat
    let large: Bool
    let sweep: Bool

    func add(to path: inout Path) {
        let geometry = centerParameters()
        let count = max(1, Int((abs(geometry.sweepAngle) / (.pi / 2)).rounded(.up)))
        let step = geometry.sweepAngle / CGFloat(count)
        let handle = 4.0 / 3.0 * tan(step / 4)
        for index in 0 ..< count {
            let first = geometry.startAngle + CGFloat(index) * step
            let second = first + step
            let end = index == count - 1 ? to : geometry.point(cos(second), sin(second))
            path.addCurve(
                to: end,
                control1: geometry.point(cos(first) - handle * sin(first), sin(first) + handle * cos(first)),
                control2: geometry.point(cos(second) + handle * sin(second), sin(second) - handle * cos(second))
            )
        }
    }

    private func centerParameters() -> Geometry {
        let cosine = cos(rotation)
        let sine = sin(rotation)
        let halfX = (from.x - to.x) / 2
        let halfY = (from.y - to.y) / 2
        let rotatedX = cosine * halfX + sine * halfY
        let rotatedY = -sine * halfX + cosine * halfY
        var radiusX = radii.width
        var radiusY = radii.height
        let overflow = rotatedX * rotatedX / (radiusX * radiusX) + rotatedY * rotatedY / (radiusY * radiusY)
        if overflow > 1 {
            radiusX *= overflow.squareRoot()
            radiusY *= overflow.squareRoot()
        }
        let squareX = radiusX * radiusX
        let squareY = radiusY * radiusY
        let denominator = squareX * rotatedY * rotatedY + squareY * rotatedX * rotatedX
        let numerator = squareX * squareY - denominator
        let factor = (large == sweep ? -1 : 1) * max(0, numerator / denominator).squareRoot()
        let centerX = factor * radiusX * rotatedY / radiusY
        let centerY = -factor * radiusY * rotatedX / radiusX
        let unitStart = CGVector(dx: (rotatedX - centerX) / radiusX, dy: (rotatedY - centerY) / radiusY)
        let unitEnd = CGVector(dx: (-rotatedX - centerX) / radiusX, dy: (-rotatedY - centerY) / radiusY)
        var sweepAngle = atan2(unitEnd.dy, unitEnd.dx) - atan2(unitStart.dy, unitStart.dx)
        if !sweep, sweepAngle > 0 {
            sweepAngle -= 2 * .pi
        }
        if sweep, sweepAngle < 0 {
            sweepAngle += 2 * .pi
        }
        return Geometry(
            center: CGPoint(
                x: cosine * centerX - sine * centerY + (from.x + to.x) / 2,
                y: sine * centerX + cosine * centerY + (from.y + to.y) / 2
            ),
            radii: CGSize(width: radiusX, height: radiusY),
            rotation: rotation,
            startAngle: atan2(unitStart.dy, unitStart.dx),
            sweepAngle: sweepAngle
        )
    }

    private struct Geometry {
        let center: CGPoint
        let radii: CGSize
        let rotation: CGFloat
        let startAngle: CGFloat
        let sweepAngle: CGFloat

        func point(_ unitX: CGFloat, _ unitY: CGFloat) -> CGPoint {
            let stretchedX = radii.width * unitX
            let stretchedY = radii.height * unitY
            return CGPoint(
                x: center.x + stretchedX * cos(rotation) - stretchedY * sin(rotation),
                y: center.y + stretchedX * sin(rotation) + stretchedY * cos(rotation)
            )
        }
    }
}
