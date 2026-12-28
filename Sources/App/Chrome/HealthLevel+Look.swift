import GrabberKit
import SwiftUI

extension HealthLevel {
    var iconKind: IconKind {
        switch self {
        case .healthy: .levelHealthy
        case .warning: .levelWarning
        case .problem: .levelProblem
        case .blocked: .levelBlocked
        }
    }

    var fixLook: ButtonLook {
        self > .warning ? .main : .standard
    }

    var name: String {
        switch self {
        case .healthy: "Healthy"
        case .warning: "Warning"
        case .problem: "Problem"
        case .blocked: "Blocked"
        }
    }

    // Nil for healthy, which has no colour of its own on a chip's edge.
    func edgeColor(_ palette: PaletteTokens) -> Color? {
        switch self {
        case .healthy: nil
        case .warning: palette.warning
        case .problem: palette.problem
        case .blocked: palette.blocked
        }
    }
}
