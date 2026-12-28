import AppKit
import GrabberKit
@testable import MediaGrabber
import SwiftUI
import XCTest

final class ThemeTests: XCTestCase {
    func test_auroraTheme_radii() {
        let theme = Theme(.aurora)
        XCTAssertEqual(theme.windowRadius, 18)
        XCTAssertEqual(theme.cardRadius, 14)
        XCTAssertEqual(theme.controlRadius, 9)
        XCTAssertEqual(theme.pillRadius, 20)
        XCTAssertEqual(theme.chipRadius, 7)
        XCTAssertEqual(theme.hairlineWidth, 1)
    }

    func testLogoColoursArePinned() {
        let hexes = ["#5EF2C8", "#8B7BFF", "#FF7A6B", "#5EF2C8"]
        XCTAssertEqual(MotifView.stops, hexes.map { Color(hex: $0) })
    }

    func test_tapeDeckTheme_shapeAndBorder() {
        let theme = Theme(.tapeDeck)
        XCTAssertEqual(theme.windowRadius, 14)
        XCTAssertEqual(theme.cardRadius, 12)
        XCTAssertEqual(theme.controlRadius, 8)
        XCTAssertEqual(theme.pillRadius, 20)
        XCTAssertEqual(theme.chipRadius, 6)
        XCTAssertEqual(theme.hairlineWidth, 2)
        XCTAssertEqual(theme.controlBorderWidth, 1.5)
        XCTAssertEqual(theme.cardShadowOffset, 8)
        XCTAssertEqual(theme.cardShadowRadius, 0)
        XCTAssertEqual(palette(for: .tapeDeckA).brand, Color(hex: "#0E5C57"))
        XCTAssertEqual(palette(for: .tapeDeckB).brand, Color(hex: "#5A2E52"))
        XCTAssertEqual(palette(for: .tapeDeckC).brand, Color(hex: "#1F3350"))
        let grid = DownloadsGridTokens.make(theme: theme)
        XCTAssertEqual(grid.hairlineWidth, 2)
        XCTAssertEqual(grid.controlBorderWidth, 1.5)
    }

    func test_mintIrisPalette_keyTokens() {
        let palette = palette(for: .auroraMintIris)
        XCTAssertEqual(palette.accent, Color(hex: "#5EF2C8"))
        XCTAssertEqual(palette.danger, Color(hex: "#FF7A6B"))
        XCTAssertEqual(palette.ground, Color(hex: "#0C1013"))
    }

    func test_eachPalette_usesItsOwnAccent() {
        let accents: [(PaletteKind, String)] = [
            (.auroraMintIris, "#5EF2C8"),
            (.auroraLimeForest, "#B6F04A"),
            (.auroraMagentaViolet, "#F25C9E"),
            (.tapeDeckA, "#D2601A"),
            (.tapeDeckB, "#E98C89"),
            (.tapeDeckC, "#2FA69A")
        ]
        for (kind, hex) in accents {
            XCTAssertEqual(palette(for: kind).accent, Color(hex: hex), "\(kind)")
        }
    }

    func test_gridTokens_followTheActivePalette() {
        let theme = Theme(themeKind: .aurora, paletteKind: .auroraLimeForest)
        let accent = DownloadsGridTokens.make(theme: theme).accent
        XCTAssertEqual(srgbHex(accent), "#B6F04A")
    }

    func test_paletteSwatch_hasTheCompactControlHeight() {
        XCTAssertEqual(AppearancePane.swatchHeight, 28)
    }

    func test_gridTokens_useTheThemeTypefaces() {
        let tapeDeck = DownloadsGridTokens.make(theme: Theme(.tapeDeck))
        XCTAssertEqual(tapeDeck.cell.familyName, "DM Sans")
        XCTAssertEqual(tapeDeck.header.familyName, "DM Mono")
        let aurora = DownloadsGridTokens.make(theme: Theme(.aurora))
        XCTAssertEqual(aurora.cell.familyName, "IBM Plex Sans")
        XCTAssertEqual(aurora.header.familyName, "JetBrains Mono")
    }

    func test_defaultEnvironmentTheme_isAuroraMintIris() {
        let theme = EnvironmentValues().theme
        XCTAssertEqual(theme.palette.accent, Color(hex: "#5EF2C8"))
    }

    func test_spacingScale() {
        XCTAssertEqual(Spacing.s1, 4)
        XCTAssertEqual(Spacing.s2, 8)
        XCTAssertEqual(Spacing.s3, 12)
        XCTAssertEqual(Spacing.s4, 16)
        XCTAssertEqual(Spacing.s5, 22)
        XCTAssertEqual(Spacing.s6, 30)
        XCTAssertEqual(Spacing.s7, 44)
    }

    @MainActor
    func test_auroraBodyFont_chosenFamilyResolves() {
        XCTAssertEqual(Theme.auroraBodyFamily, "IBM Plex Sans")
        XCTAssertEqual(Theme(.aurora).bodyFamily, "IBM Plex Sans")
        XCTAssertEqual(Theme(.aurora).displayFamily, "Sora")
        XCTAssertEqual(Theme(.aurora).monoFamily, "JetBrains Mono")
        XCTAssertEqual(Theme(.tapeDeck).displayFamily, "Bricolage Grotesque")
        XCTAssertEqual(Theme(.tapeDeck).bodyFamily, "DM Sans")
        XCTAssertEqual(Theme(.tapeDeck).monoFamily, "DM Mono")
    }

    private func srgbHex(_ color: NSColor) -> String {
        let resolved = color.usingColorSpace(.sRGB) ?? color
        let red = Int((resolved.redComponent * 255).rounded())
        let green = Int((resolved.greenComponent * 255).rounded())
        let blue = Int((resolved.blueComponent * 255).rounded())
        return String(format: "#%02X%02X%02X", red, green, blue)
    }

    @MainActor
    func test_motifView_staticUnderReduceMotion() {
        let view = MotifView(isActive: true, size: 20)
        XCTAssertFalse(view.isSpinning(reduceMotion: true))
        XCTAssertTrue(view.isSpinning(reduceMotion: false))
    }

    private let allPalettes: [PaletteKind] = [
        .auroraMintIris, .auroraLimeForest, .auroraMagentaViolet,
        .tapeDeckA, .tapeDeckB, .tapeDeckC
    ]

    func test_textTokensReach4Dot5OnEverySurface() {
        for kind in allPalettes {
            let palette = palette(for: kind)
            let texts = [
                ("text", palette.text), ("dim", palette.dim), ("faint", palette.faint),
                ("accentInk", palette.accentInk), ("dangerInk", palette.dangerInk), ("warn", palette.warn)
            ]
            for (name, text) in texts {
                for surface in [palette.ground, palette.panelSolid, palette.panel] {
                    XCTAssertGreaterThanOrEqual(ratio(text, on: surface, over: palette.ground), 4.5, "\(kind) \(name)")
                }
            }
        }
    }

    func test_filledButtonLabelsReach4Dot5() {
        for kind in allPalettes {
            let palette = palette(for: kind)
            let pairs = [
                (palette.onAccent, palette.goFillStart), (palette.onAccent, palette.goFillEnd),
                (palette.onDanger, palette.dangerFill)
            ]
            for (label, fill) in pairs {
                XCTAssertGreaterThanOrEqual(ratio(label, on: fill, over: palette.ground), 4.5, "\(kind)")
            }
        }
    }

    func test_tapeDeckFilledButtonFollowsThePalette() {
        let expected: [(PaletteKind, [String])] = [
            (.tapeDeckA, ["#DE7126", "#E4A11B"]),
            (.tapeDeckB, ["#E98C89", "#E8B24A"]),
            (.tapeDeckC, ["#2FA69A", "#F2B12E"])
        ]
        for (kind, hexes) in expected {
            let (go, ring) = (hexes[0], hexes[1])
            XCTAssertEqual(palette(for: kind).goFillStart, Color(hex: go), "\(kind)")
            XCTAssertEqual(palette(for: kind).goFillEnd, Color(hex: go), "\(kind)")
            XCTAssertEqual(palette(for: kind).ringA, Color(hex: ring), "\(kind)")
        }
    }

    func test_tapeDeckTextTokens() {
        let expected: [(PaletteKind, [String])] = [
            (.tapeDeckA, ["#6E604B", "#915402"]),
            (.tapeDeckB, ["#6A6068", "#885914"]),
            (.tapeDeckC, ["#5B6269", "#7F5B1A"])
        ]
        for (kind, hexes) in expected {
            let (faint, warn) = (hexes[0], hexes[1])
            XCTAssertEqual(palette(for: kind).dim, Color(hex: faint), "\(kind)")
            XCTAssertEqual(palette(for: kind).faint, Color(hex: faint), "\(kind)")
            XCTAssertEqual(palette(for: kind).warn, Color(hex: warn), "\(kind)")
        }
    }

    private func ratio(_ text: Color, on surface: Color, over ground: Color) -> Double {
        contrastRatio(relativeLuminance(text, over: ground), relativeLuminance(surface, over: ground))
    }

    private func relativeLuminance(_ color: Color, over background: Color) -> Double {
        let top = color.resolve(in: EnvironmentValues())
        let base = background.resolve(in: EnvironmentValues())
        let alpha = Double(top.opacity)
        func blend(_ front: Float, _ back: Float) -> Double {
            linearize(Double(front) * alpha + Double(back) * (1 - alpha))
        }
        return 0.2126 * blend(top.red, base.red)
            + 0.7152 * blend(top.green, base.green)
            + 0.0722 * blend(top.blue, base.blue)
    }

    private func linearize(_ component: Double) -> Double {
        component <= 0.03928 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
    }

    private func contrastRatio(_ luminance1: Double, _ luminance2: Double) -> Double {
        let light = max(luminance1, luminance2)
        let dark = min(luminance1, luminance2)
        return (light + 0.05) / (dark + 0.05)
    }
}
