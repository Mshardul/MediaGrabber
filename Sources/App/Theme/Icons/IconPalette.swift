import SwiftUI

struct IconPalette: Hashable {
    enum Variant: Hashable {
        case standard
        case danger
        case warn
        case healthy
        case warning
        case problem
        case blocked
        case tint(Color)
    }

    let primary: Color
    let secondary: Color
    let paper: Color
    let glow: Color?

    init(theme: Theme, variant: Variant = .standard) {
        let tokens = theme.palette
        let tones: (primary: Color, secondary: Color) = switch variant {
        case .standard: (tokens.accentInk, tokens.accent2)
        case .danger: (tokens.dangerInk, tokens.dangerInk)
        case .warn: (tokens.warn, tokens.warn)
        case .healthy: (tokens.healthy, tokens.healthy)
        case .warning: (tokens.warning, tokens.warning)
        case .problem: (tokens.problem, tokens.problem)
        case .blocked: (tokens.blocked, tokens.blocked)
        case let .tint(color): (color, color)
        }
        let glowSource = switch variant {
        case .healthy, .warning, .problem, .blocked: tones.primary
        case .standard, .danger, .warn, .tint: tokens.accent
        }
        primary = tones.primary
        secondary = tones.secondary
        paper = tokens.panelSolid
        glow = theme.kind == .aurora ? glowSource.opacity(0.45) : nil
    }

    func color(_ tone: IconTone) -> Color {
        switch tone {
        case .primary: primary
        case .secondary: secondary
        case .paper: paper
        }
    }
}
