import AppKit
import GrabberKit
import SwiftUI

struct TypeStyle: Equatable {
    let family: String
    let size: CGFloat
    let weight: Font.Weight
    let tracking: CGFloat
    let uppercase: Bool
    let lineSpacing: CGFloat
}

private enum TypeFace {
    case display, body, mono
}

private enum TypeWeight {
    case regular, semibold, display, strong
}

private struct TypeSpec {
    let face: TypeFace
    let size: CGFloat
    let weight: TypeWeight
    var trackingEm: CGFloat = 0
    var lineHeight: CGFloat?
    var uppercase = false
}

private extension TypeRole {
    var spec: TypeSpec {
        switch self {
        case .hero: TypeSpec(face: .display, size: 32, weight: .display, trackingEm: -0.03, lineHeight: 1.04)
        case .onboardingHeadline: TypeSpec(face: .display, size: 26, weight: .display, lineHeight: 1.05)
        case .pageTitle: TypeSpec(face: .display, size: 20, weight: .display, lineHeight: 1.2)
        case .sectionHeading: TypeSpec(face: .display, size: 18, weight: .display, lineHeight: 1.3)
        case .brand: TypeSpec(face: .display, size: 16, weight: .display)
        case .dialogTitle: TypeSpec(face: .display, size: 15, weight: .display)
        case .largeButton: TypeSpec(face: .display, size: 14, weight: .display)
        case .button: TypeSpec(face: .body, size: 12, weight: .semibold)
        case .body: TypeSpec(face: .body, size: 13, weight: .regular, lineHeight: 1.6)
        case .bodyStrong: TypeSpec(face: .body, size: 13, weight: .strong, lineHeight: 1.6)
        case .small: TypeSpec(face: .body, size: 12, weight: .regular, lineHeight: 1.5)
        case .smallStrong: TypeSpec(face: .body, size: 12, weight: .strong, lineHeight: 1.5)
        case .field: TypeSpec(face: .mono, size: 13, weight: .regular)
        case .kicker: TypeSpec(face: .mono, size: 11, weight: .regular, trackingEm: 0.16, uppercase: true)
        case .tableHeader: TypeSpec(face: .mono, size: 10, weight: .regular, trackingEm: 0.08, uppercase: true)
        case .data: TypeSpec(face: .mono, size: 11, weight: .regular)
        case .badge: TypeSpec(face: .mono, size: 10, weight: .semibold)
        }
    }
}

extension Theme {
    // The system already leads lines at about this multiple of the size.
    private static let naturalLineHeight: CGFloat = 1.2

    func style(_ role: TypeRole) -> TypeStyle {
        let spec = role.spec
        let extra = (spec.lineHeight ?? Self.naturalLineHeight) - Self.naturalLineHeight
        return TypeStyle(
            family: family(spec.face),
            size: spec.size,
            weight: weight(spec.weight),
            tracking: spec.trackingEm * spec.size,
            uppercase: spec.uppercase,
            lineSpacing: max(0, extra * spec.size)
        )
    }

    func font(_ role: TypeRole) -> Font {
        let style = style(role)
        let design: Font.Design = role.spec.face == .mono ? .monospaced : .default
        guard NSFont(name: style.family, size: style.size) != nil else {
            return .system(size: style.size, weight: style.weight, design: design)
        }
        return .custom(style.family, size: style.size).weight(style.weight)
    }

    func nsFont(_ role: TypeRole) -> NSFont {
        let style = style(role)
        let weight = nsWeight(role.spec.weight)
        let descriptor = NSFontDescriptor(fontAttributes: [
            .family: style.family,
            .traits: [NSFontDescriptor.TraitKey.weight: weight.rawValue]
        ])
        if NSFont(name: style.family, size: style.size) != nil,
           let font = NSFont(descriptor: descriptor, size: style.size)
        {
            return font
        }
        return role.spec.face == .mono
            ? .monospacedSystemFont(ofSize: style.size, weight: weight)
            : .systemFont(ofSize: style.size, weight: weight)
    }

    private func family(_ face: TypeFace) -> String {
        switch face {
        case .display: displayFamily
        case .body: bodyFamily
        case .mono: monoFamily
        }
    }

    private func weight(_ weight: TypeWeight) -> Font.Weight {
        switch weight {
        case .regular: .regular
        case .semibold: .semibold
        case .display: kind == .aurora ? .semibold : .heavy
        case .strong: kind == .aurora ? .semibold : .bold
        }
    }

    private func nsWeight(_ weight: TypeWeight) -> NSFont.Weight {
        switch weight {
        case .regular: .regular
        case .semibold: .semibold
        case .display: kind == .aurora ? .semibold : .heavy
        case .strong: kind == .aurora ? .semibold : .bold
        }
    }
}
