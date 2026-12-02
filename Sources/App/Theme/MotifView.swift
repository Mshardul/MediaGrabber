import SwiftUI

public enum MotifMood: Sendable {
    case waiting
    case resting
    case clouded
    case searching
}

struct MotifView: View {
    var isActive: Bool
    var size: CGFloat
    var mood: MotifMood = .waiting
    var spinDuration: Double = 6.0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let stops: [Color] = [
        Color(hex: "#5EF2C8"),
        Color(hex: "#8B7BFF"),
        Color(hex: "#FF7A6B"),
        Color(hex: "#5EF2C8")
    ]

    static let cloudedStops: [Color] = [
        Color(hex: "#FFB347"),
        Color(hex: "#FF8C42"),
        Color(hex: "#FF6B6B"),
        Color(hex: "#FFB347")
    ]

    static let restingStops: [Color] = [
        Color(hex: "#8B7BFF"),
        Color(hex: "#5EF2C8"),
        Color(hex: "#8B7BFF"),
        Color(hex: "#8B7BFF")
    ]

    func isSpinning(reduceMotion: Bool) -> Bool {
        isActive && !reduceMotion && !RunMode.isScreenshotTour
    }

    private var gradientStops: [Color] {
        switch mood {
        case .waiting, .searching: Self.stops
        case .clouded: Self.cloudedStops
        case .resting: Self.restingStops
        }
    }

    var body: some View {
        TimelineView(.animation(paused: !isSpinning(reduceMotion: reduceMotion))) { context in
            let angle = isSpinning(reduceMotion: reduceMotion)
                ? Angle.degrees(context.date.timeIntervalSinceReferenceDate
                    .truncatingRemainder(dividingBy: spinDuration) / spinDuration * 360)
                : .zero
            Circle()
                .fill(AngularGradient(colors: gradientStops, center: .center))
                .rotationEffect(angle)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
