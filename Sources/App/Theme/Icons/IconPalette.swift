import SwiftUI

struct IconPalette: Hashable {
    enum Variant: Hashable {
        case standard
        case danger
    }

    let primary: Color
    let secondary: Color
    let paper: Color
    let glow: Color?

    init(theme: Theme, variant: Variant = .standard) {
        let tokens = theme.palette
        paper = tokens.panelSolid
        glow = theme.kind == .aurora ? tokens.accent.opacity(0.45) : nil
        switch variant {
        case .standard:
            primary = tokens.accentInk
            secondary = tokens.accent2
        case .danger:
            primary = tokens.dangerInk
            secondary = tokens.dangerInk
        }
    }

    func color(_ tone: IconTone) -> Color {
        switch tone {
        case .primary: primary
        case .secondary: secondary
        case .paper: paper
        }
    }
}
