@testable import MediaGrabber
import XCTest

final class InteractionLookTests: XCTestCase {
    func test_hoverDiffersByTheme() {
        let aurora = InteractionLook.resolve(.aurora, .control, InteractionState(hovered: true))
        XCTAssertTrue(aurora.edge)
        XCTAssertEqual(aurora.glowRadius, 16)
        XCTAssertEqual(aurora.lift, 0)
        let tapeDeck = InteractionLook.resolve(.tapeDeck, .control, InteractionState(hovered: true))
        XCTAssertEqual(tapeDeck.lift, 1)
        XCTAssertEqual(tapeDeck.hardShadow, 3)
        XCTAssertEqual(tapeDeck.glowRadius, 0)
    }

    func test_pressedMovesNothing() {
        for theme in [Theme(.aurora).kind, Theme(.tapeDeck).kind] {
            let look = InteractionLook.resolve(theme, .control, InteractionState(hovered: true, pressed: true))
            XCTAssertEqual(look.lift, 0)
            XCTAssertEqual(look.hardShadow, 0)
            XCTAssertTrue(look.innerEdge)
        }
    }

    func test_listRowTints() {
        let hovered = InteractionLook.resolve(.aurora, .listRow, InteractionState(hovered: true))
        XCTAssertEqual(hovered.washOpacity, 0.06)
        XCTAssertFalse(hovered.edge)
        XCTAssertEqual(hovered.glowRadius, 0)
        let pressed = InteractionLook.resolve(.tapeDeck, .listRow, InteractionState(pressed: true))
        XCTAssertEqual(pressed.washOpacity, 0.12)
        XCTAssertEqual(pressed.lift, 0)
    }

    func test_focusRing() {
        let aurora = InteractionLook.resolve(.aurora, .control, InteractionState(focused: true))
        let tapeDeck = InteractionLook.resolve(.tapeDeck, .control, InteractionState(focused: true))
        XCTAssertEqual(aurora.ringWidth, 2)
        XCTAssertEqual(aurora.ringOffset, 2)
        XCTAssertEqual(tapeDeck.ringOffset, 3)
    }

    func test_disabledShowsNoState() {
        let state = InteractionState(hovered: true, pressed: true, focused: true, enabled: false)
        let look = InteractionLook.resolve(.tapeDeck, .control, state)
        var resting = InteractionLook()
        resting.opacity = 0.45
        XCTAssertEqual(look, resting)
    }

    func test_checkboxHasNoHover() {
        let look = InteractionLook.resolve(.aurora, .checkbox, InteractionState(hovered: true))
        XCTAssertEqual(look, InteractionLook())
    }

    func test_focusRingGlowsOnlyOnAuroraControls() {
        let focused = InteractionState(focused: true)
        XCTAssertEqual(InteractionLook.resolve(.aurora, .control, focused).ringGlow, 14)
        XCTAssertEqual(InteractionLook.resolve(.tapeDeck, .control, focused).ringGlow, 0)
        XCTAssertEqual(InteractionLook.resolve(.aurora, .listRow, focused).ringGlow, 0)
    }
}
