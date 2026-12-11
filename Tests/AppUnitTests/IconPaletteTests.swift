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

    func test_onlyRemove_usesTheDangerVariant() {
        XCTAssertEqual(IconKind.remove.iconVariant, .danger)
        XCTAssertEqual(IconKind.pause.iconVariant, .standard)
    }

    func test_everyPalette_rendersEveryRowActionGlyph() throws {
        for kind in PaletteKind.allCases {
            let theme = Theme(themeKind: kind.rawValue.hasPrefix("aurora") ? .aurora : .tapeDeck, paletteKind: kind)
            for action in RowAction.allCases {
                let name = try XCTUnwrap(action.iconKind.drawnName)
                let palette = IconPalette(theme: theme, variant: action.iconKind.iconVariant)
                let image = IconImage.make(name, palette: palette, theme: theme, size: 15)
                XCTAssertEqual(try XCTUnwrap(image).size, CGSize(width: 15, height: 15), "\(kind) \(action)")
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
