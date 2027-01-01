import GrabberKit
import SwiftUI

struct PaletteTokens: Equatable {
    let ground: Color
    let panelSolid: Color
    let panel: Color
    let panelHi: Color
    let toggleOffTrack: Color
    let toggleOffKnob: Color
    let stroke: Color
    let hair: Color

    let text: Color
    let dim: Color
    let faint: Color
    let headline: Color
    let onAccent: Color

    let accent: Color
    let accent2: Color
    let accentInk: Color
    let warn: Color
    let danger: Color
    let dangerInk: Color
    let dangerFill: Color
    let onDanger: Color
    let healthy: Color
    let warning: Color
    let problem: Color
    let blocked: Color
    let ringA: Color
    let bannerShade: Color

    let goFillStart: Color
    let goFillEnd: Color
    let barFillStart: Color
    let barFillEnd: Color
    let bannerFillStart: Color
    let bannerFillEnd: Color
    let glowA: Color
    let glowB: Color
    let brand: Color
}

func palette(for kind: PaletteKind) -> PaletteTokens {
    switch kind {
    case .auroraMintIris: .auroraMintIris
    case .auroraLimeForest: .auroraLimeForest
    case .auroraMagentaViolet: .auroraMagentaViolet
    case .tapeDeckA: .tapeDeckTealRust
    case .tapeDeckB: .tapeDeckPlumBlush
    case .tapeDeckC: .tapeDeckNavyAqua
    }
}

extension PaletteTokens {
    static let auroraMintIris = PaletteTokens(
        ground: Color(hex: "#0C1013"),
        panelSolid: Color(hex: "#0E1117"),
        panel: Color(white: 1, opacity: 0.05),
        panelHi: Color(white: 1, opacity: 0.08),
        toggleOffTrack: Color(white: 1, opacity: 0.08),
        toggleOffKnob: Color(hex: "#9AA3B2"),
        stroke: Color(white: 1, opacity: 0.12),
        hair: Color(white: 1, opacity: 0.06),
        text: Color(hex: "#EDF0F5"),
        dim: Color(hex: "#9AA3B2"),
        faint: Color(hex: "#858D97"),
        headline: Color(hex: "#F4F6FA"),
        onAccent: Color(hex: "#07080B"),
        accent: Color(hex: "#5EF2C8"),
        accent2: Color(hex: "#8B7BFF"),
        accentInk: Color(hex: "#5EF2C8"),
        warn: Color(hex: "#FFC24B"),
        danger: Color(hex: "#FF7A6B"),
        dangerInk: Color(hex: "#FF7A6B"),
        dangerFill: Color(hex: "#FF7A6B"),
        onDanger: Color(hex: "#07080B"),
        healthy: Color(hex: "#5EE08A"),
        warning: Color(hex: "#FFD84B"),
        problem: Color(hex: "#FF9142"),
        blocked: Color(hex: "#FF6B6B"),
        ringA: Color(hex: "#5EF2C8"),
        bannerShade: Color.black.opacity(0.16),
        goFillStart: Color(hex: "#5EF2C8"),
        goFillEnd: Color(hex: "#8B7BFF"),
        barFillStart: Color(hex: "#5EF2C8"),
        barFillEnd: Color(hex: "#8B7BFF"),
        bannerFillStart: Color(hex: "#FF7A6B"),
        bannerFillEnd: Color(hex: "#FFC24B"),
        glowA: Color(red: 94 / 255, green: 242 / 255, blue: 200 / 255, opacity: 0.14),
        glowB: Color(red: 139 / 255, green: 123 / 255, blue: 255 / 255, opacity: 0.16),
        brand: .clear
    )

    static let auroraLimeForest = aurora(
        ground: "#0A0F0C",
        panelSolid: "#0C1210",
        stroke: Color(red: 190 / 255, green: 255 / 255, blue: 210 / 255, opacity: 0.13),
        text: "#E9F2EC",
        dim: "#93A99C",
        faint: "#809188",
        headline: "#F2F8F3",
        accent: "#B6F04A",
        accent2: "#4ED6A0",
        warn: "#F2C14E",
        danger: "#FF6F6F",
        goEnd: "#4ED6A0",
        bannerStart: "#FF6F6F",
        glowA: ("#B6F04A", 0.16),
        glowB: ("#4ED6A0", 0.14)
    )

    static let auroraMagentaViolet = aurora(
        ground: "#100C14",
        panelSolid: "#120E16",
        stroke: Color(red: 230 / 255, green: 190 / 255, blue: 255 / 255, opacity: 0.14),
        text: "#F1EAF5",
        dim: "#A996B5",
        faint: "#94879E",
        headline: "#F7F2FA",
        accent: "#F25C9E",
        accent2: "#9B6BFF",
        warn: "#FFC24B",
        danger: "#FF6B6B",
        goEnd: "#9B6BFF",
        bannerStart: "#FF6B6B",
        glowA: ("#F25C9E", 0.16),
        glowB: ("#9B6BFF", 0.16)
    )

    static let tapeDeckTealRust = tapeDeck(
        ground: "#F3E9D8",
        surface: "#FBF4E6",
        ink: "#2B2118",
        muted: "#6E604B",
        accent: "#D2601A",
        accent2: "#0E5C57",
        accentInk: "#9D4C19",
        warn: "#915402",
        danger: "#B4472A",
        dangerInk: "#A64328",
        go: "#DE7126",
        ring: "#E4A11B",
        bar: "#9D4C19"
    )

    static let tapeDeckPlumBlush = tapeDeck(
        ground: "#EFE9E9",
        surface: "#FBF5F5",
        ink: "#281E26",
        muted: "#6A6068",
        accent: "#E98C89",
        accent2: "#5A2E52",
        accentInk: "#875457",
        warn: "#885914",
        danger: "#C25B57",
        dangerInk: "#9A4B4A",
        go: "#E98C89",
        ring: "#E8B24A",
        bar: "#875457"
    )

    static let tapeDeckNavyAqua = tapeDeck(
        ground: "#E7E9E7",
        surface: "#F5F6F3",
        ink: "#1B222A",
        muted: "#5B6269",
        accent: "#2FA69A",
        accent2: "#1F3350",
        accentInk: "#266C69",
        warn: "#7F5B1A",
        danger: "#D9694C",
        dangerInk: "#934F3F",
        go: "#2FA69A",
        ring: "#F2B12E",
        bar: "#266C69"
    )

    // swiftlint:disable:next function_parameter_count
    private static func aurora(
        ground: String,
        panelSolid: String,
        stroke: Color,
        text: String,
        dim: String,
        faint: String,
        headline: String,
        accent: String,
        accent2: String,
        warn: String,
        danger: String,
        goEnd: String,
        bannerStart: String,
        glowA: (String, Double),
        glowB: (String, Double)
    ) -> PaletteTokens {
        PaletteTokens(
            ground: Color(hex: ground),
            panelSolid: Color(hex: panelSolid),
            panel: Color(white: 1, opacity: 0.05),
            panelHi: Color(white: 1, opacity: 0.08),
            toggleOffTrack: Color(white: 1, opacity: 0.08),
            toggleOffKnob: Color(hex: dim),
            stroke: stroke,
            hair: Color(white: 1, opacity: 0.06),
            text: Color(hex: text),
            dim: Color(hex: dim),
            faint: Color(hex: faint),
            headline: Color(hex: headline),
            onAccent: Color(hex: "#07080B"),
            accent: Color(hex: accent),
            accent2: Color(hex: accent2),
            accentInk: Color(hex: accent),
            warn: Color(hex: warn),
            danger: Color(hex: danger),
            dangerInk: Color(hex: danger),
            dangerFill: Color(hex: danger),
            onDanger: Color(hex: "#07080B"),
            healthy: Color(hex: "#5EE08A"),
            warning: Color(hex: "#FFD84B"),
            problem: Color(hex: "#FF9142"),
            blocked: Color(hex: "#FF6B6B"),
            ringA: Color(hex: accent),
            bannerShade: Color.black.opacity(0.16),
            goFillStart: Color(hex: accent),
            goFillEnd: Color(hex: goEnd),
            barFillStart: Color(hex: accent),
            barFillEnd: Color(hex: goEnd),
            bannerFillStart: Color(hex: bannerStart),
            bannerFillEnd: Color(hex: warn),
            glowA: Color(hex: glowA.0).opacity(glowA.1),
            glowB: Color(hex: glowB.0).opacity(glowB.1),
            brand: .clear
        )
    }

    // swiftlint:disable:next function_parameter_count
    private static func tapeDeck(
        ground: String,
        surface: String,
        ink: String,
        muted: String,
        accent: String,
        accent2: String,
        accentInk: String,
        warn: String,
        danger: String,
        dangerInk: String,
        go: String,
        ring: String,
        bar: String
    ) -> PaletteTokens {
        let inkColor = Color(hex: ink)
        let accentColor = Color(hex: accent)
        return PaletteTokens(
            ground: Color(hex: ground),
            panelSolid: Color(hex: surface),
            panel: Color(hex: ground),
            panelHi: Color.black.opacity(0.04),
            toggleOffTrack: Color(hex: ground),
            toggleOffKnob: Color(hex: muted),
            stroke: inkColor,
            hair: inkColor.opacity(0.18),
            text: inkColor,
            dim: Color(hex: muted),
            faint: Color(hex: muted),
            headline: inkColor,
            onAccent: inkColor,
            accent: accentColor,
            accent2: Color(hex: accent2),
            accentInk: Color(hex: accentInk),
            warn: Color(hex: warn),
            danger: Color(hex: danger),
            dangerInk: Color(hex: dangerInk),
            dangerFill: Color(hex: dangerInk),
            onDanger: Color(hex: "#FFFFFF"),
            healthy: Color(hex: "#2E7D32"),
            warning: Color(hex: "#F2C200"),
            problem: Color(hex: "#E8710A"),
            blocked: Color(hex: "#B3261E"),
            ringA: Color(hex: ring),
            bannerShade: Color.black.opacity(0.16),
            goFillStart: Color(hex: go),
            goFillEnd: Color(hex: go),
            barFillStart: Color(hex: bar),
            barFillEnd: Color(hex: bar),
            bannerFillStart: accentColor,
            bannerFillEnd: accentColor,
            glowA: .clear,
            glowB: .clear,
            brand: Color(hex: accent2)
        )
    }
}

extension Color {
    // #RRGGBB or #RRGGBBAA; falls back to .clear on a malformed string.
    init(hex: String) {
        let raw = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard let value = UInt64(raw, radix: 16) else {
            self = .clear
            return
        }
        let red, green, blue, alpha: Double
        switch raw.count {
        case 6:
            red = Double((value >> 16) & 0xFF) / 255
            green = Double((value >> 8) & 0xFF) / 255
            blue = Double(value & 0xFF) / 255
            alpha = 1
        case 8:
            red = Double((value >> 24) & 0xFF) / 255
            green = Double((value >> 16) & 0xFF) / 255
            blue = Double((value >> 8) & 0xFF) / 255
            alpha = Double(value & 0xFF) / 255
        default:
            self = .clear
            return
        }
        self = Color(.sRGB, red: red, green: green, blue: blue, opacity: alpha)
    }
}
