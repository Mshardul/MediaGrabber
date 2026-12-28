import GrabberKit
import SwiftUI

enum InteractionSurface {
    case control, listRow, link, checkbox
}

struct InteractionState: Equatable {
    var hovered = false
    var pressed = false
    var focused = false
    var enabled = true
}

struct InteractionLook: Equatable {
    var edge = false
    var glowRadius: CGFloat = 0
    var innerEdge = false
    var lift: CGFloat = 0
    var hardShadow: CGFloat = 0
    var washOpacity: Double = 0
    var ringWidth: CGFloat = 0
    var ringOffset: CGFloat = 0
    var ringGlow: CGFloat = 0
    var underline = false
    var opacity: Double = 1

    static let hoverWash = 0.06
    static let pressedWash = 0.12
    static let disabledOpacity = 0.45

    static func resolve(
        _ theme: ThemeKind,
        _ surface: InteractionSurface,
        _ state: InteractionState
    ) -> InteractionLook {
        var look = InteractionLook()
        guard state.enabled else {
            look.opacity = disabledOpacity
            return look
        }
        if state.focused {
            look.ringWidth = 2
            look.ringOffset = surface == .listRow ? 0 : (theme == .aurora ? 2 : 3)
            look.ringGlow = theme == .aurora && surface != .listRow ? 14 : 0
        }
        switch surface {
        case .control:
            look.applyControl(theme, state)
        case .listRow:
            look.washOpacity = state.pressed ? pressedWash : (state.hovered ? hoverWash : 0)
        case .link:
            look.underline = state.hovered
        case .checkbox:
            break
        }
        return look
    }

    private mutating func applyControl(_ theme: ThemeKind, _ state: InteractionState) {
        if state.pressed {
            innerEdge = true
            glowRadius = theme == .aurora ? 12 : 0
        } else if state.hovered {
            if theme == .aurora {
                edge = true
                glowRadius = 16
            } else {
                lift = 1
                hardShadow = 3
            }
        }
    }
}
