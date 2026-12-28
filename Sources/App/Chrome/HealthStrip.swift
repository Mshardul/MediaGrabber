import GrabberKit
import SwiftUI

struct HealthStrip: View {
    let chips: [HealthChip]
    let onOpen: (HealthCategory) -> Void

    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: Spacing.s2) {
            ForEach(chips) { chip in
                chipView(chip)
            }
            Spacer()
        }
        .padding(.horizontal, Spacing.s5)
        .padding(.vertical, Spacing.s2)
        .background(theme.kind == .tapeDeck ? theme.palette.ground : .clear)
    }

    private func chipView(_ chip: HealthChip) -> some View {
        let edge = chip.level?.edgeColor(theme.palette)
        return Button {
            onOpen(chip.category)
        } label: {
            chipLabel(chip, edge: edge)
        }
        .pillButton(edgeTint: edge)
        .disabled(chip.level == nil || chip.isBusy)
        .accessibilityLabel(chip.spokenLabel)
    }

    private func chipLabel(_ chip: HealthChip, edge: Color?) -> some View {
        HStack(spacing: Spacing.s2) {
            Icon(chip.iconKind)
            Text(chip.name)
                .textRole(.data)
                .foregroundStyle(theme.palette.text)
            mark(chip)
                .frame(width: IconSize.standard.rawValue, height: IconSize.standard.rawValue)
        }
        .padding(.horizontal, Spacing.s3)
        .padding(.vertical, Spacing.s1 + 1)
        .background(theme.palette.panel, in: Capsule())
        .overlay(Capsule().stroke(
            edge ?? theme.palette.stroke,
            // An issue's edge is heavier, so its level does not rest on colour alone.
            lineWidth: theme.controlBorderWidth + (edge == nil ? 0 : theme.hairlineWidth)
        ))
    }

    func isPulsing(_ isBusy: Bool, reduceMotion: Bool) -> Bool {
        isBusy && !reduceMotion && !RunMode.isScreenshotTour
    }

    @ViewBuilder
    private func mark(_ chip: HealthChip) -> some View {
        if let level = chip.level, !chip.isBusy {
            Icon(level.iconKind)
        } else {
            TimelineView(.animation(paused: !isPulsing(true, reduceMotion: reduceMotion))) { context in
                let opacity = isPulsing(true, reduceMotion: reduceMotion)
                    ? 0.4 + 0.6 * abs(context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: 1.2) / 1.2 * 2 - 1)
                    : 1.0
                Circle()
                    .fill(theme.palette.faint)
                    .frame(width: 7, height: 7)
                    .opacity(opacity)
            }
        }
    }
}
