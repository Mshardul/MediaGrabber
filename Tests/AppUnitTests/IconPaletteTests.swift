import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class IconPaletteTests: XCTestCase {
    func test_aurora_usesTheAccentsAndAGlow() {
        let theme = Theme(themeKind: .aurora, paletteKind: .auroraMagentaViolet)
        let palette = IconPalette(theme: theme)
        XCTAssertEqual(palette.primary, theme.palette.accentInk)
        XCTAssertEqual(palette.secondary, theme.palette.accent2)
        XCTAssertNotNil(palette.glow)
    }

    func test_tapeDeck_usesTheDarkerInkAndNoGlow() {
        let theme = Theme(themeKind: .tapeDeck, paletteKind: .tapeDeckA)
        let palette = IconPalette(theme: theme)
        XCTAssertEqual(palette.primary, theme.palette.accentInk)
        XCTAssertNotEqual(palette.primary, theme.palette.accent)
        XCTAssertEqual(palette.paper, theme.palette.panelSolid)
        XCTAssertNil(palette.glow)
    }

    func test_dangerVariant_putsBothTonesInTheDangerInk() {
        let theme = Theme(themeKind: .tapeDeck, paletteKind: .tapeDeckB)
        let palette = IconPalette(theme: theme, variant: .danger)
        XCTAssertEqual(palette.primary, theme.palette.dangerInk)
        XCTAssertEqual(palette.secondary, theme.palette.dangerInk)
    }

    func test_kinds_takeTheirVariant() {
        for kind in [IconKind.trash, .stateFailed, .dialogError] {
            XCTAssertEqual(kind.variant, .danger)
        }
        XCTAssertEqual(IconKind.dialogWarning.variant, .warn)
        XCTAssertEqual(IconKind.levelHealthy.variant, .healthy)
        XCTAssertEqual(IconKind.levelWarning.variant, .warning)
        XCTAssertEqual(IconKind.levelProblem.variant, .problem)
        XCTAssertEqual(IconKind.levelBlocked.variant, .blocked)
        XCTAssertEqual(IconKind.pause.variant, .standard)
    }

    func test_tintVariant_putsBothTonesInTheTint() {
        let theme = Theme(.aurora)
        let palette = IconPalette(theme: theme, variant: .tint(theme.palette.dim))
        XCTAssertEqual(palette.primary, theme.palette.dim)
        XCTAssertEqual(palette.secondary, theme.palette.dim)
    }

    func test_levelVariant_usesTheLevelColour() {
        let theme = Theme(.tapeDeck, palette: .tapeDeckTealRust)
        XCTAssertEqual(IconPalette(theme: theme, variant: .problem).primary, theme.palette.problem)
    }

    func test_levelColoursDifferInEveryPalette() {
        for kind in PaletteKind.allCases {
            let theme = Theme(themeKind: kind.rawValue.hasPrefix("aurora") ? .aurora : .tapeDeck, paletteKind: kind)
            let colours = HealthLevel.allCases.map {
                IconPalette(theme: theme, variant: $0.iconKind.variant).primary
            }
            XCTAssertEqual(Set(colours).count, HealthLevel.allCases.count, "\(kind)")
            XCTAssertFalse(colours.contains(theme.palette.accent), "\(kind)")
        }
    }

    func test_everyPalette_rendersEveryIcon() throws {
        for kind in PaletteKind.allCases {
            let theme = Theme(themeKind: kind.rawValue.hasPrefix("aurora") ? .aurora : .tapeDeck, paletteKind: kind)
            for icon in IconKind.allCases {
                let palette = IconPalette(theme: theme, variant: icon.variant)
                let image = IconImage.make(icon, palette: palette, theme: theme, size: 15)
                XCTAssertEqual(
                    try XCTUnwrap(image).alignmentRect.size,
                    CGSize(width: 15, height: 15),
                    "\(kind) \(icon)"
                )
            }
        }
    }

    func test_renderedGlyph_isReusedForTheSameLook() throws {
        let theme = Theme(themeKind: .aurora, paletteKind: .auroraMintIris)
        let palette = IconPalette(theme: theme)
        let first = try XCTUnwrap(IconImage.make(.pause, palette: palette, theme: theme, size: 15))
        let second = try XCTUnwrap(IconImage.make(.pause, palette: palette, theme: theme, size: 15))
        XCTAssertTrue(first === second)
    }
}
