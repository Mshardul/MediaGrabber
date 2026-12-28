@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class AlertCenterTests: XCTestCase {
    private func item(_ text: String, stays: Bool = false) -> AlertItem {
        AlertItem(level: .healthy, text: text, staysUntilClosed: stays)
    }

    func test_sameKeyReplacesTheOlderAlert() {
        let center = AlertCenter()
        center.enqueue(AlertItem(level: .warning, text: "old", replaceKey: "k"))
        center.enqueue(AlertItem(level: .warning, text: "new", replaceKey: "k"))
        XCTAssertEqual(center.items.map(\.text), ["new"])
    }

    func test_onlyATimedAlertIsCutToOneLine() {
        XCTAssertEqual(AlertItem(level: .healthy, text: "a").lineLimit, 1)
        XCTAssertNil(AlertItem(level: .problem, text: "b", staysUntilClosed: true).lineLimit)
    }

    func test_fillIsOpaquePanel() {
        let palette = palette(for: .auroraMintIris)
        XCTAssertEqual(AlertChrome.fill(palette).description, palette.panelSolid.description)
    }

    func test_hasAShadow() {
        XCTAssertEqual(AlertChrome.shadowY, 12)
        XCTAssertGreaterThan(AlertChrome.shadowRadius, 0)
    }

    func test_sitsClearOfTheBanner() {
        XCTAssertEqual(AlertChrome.bottomInset(bannerHeight: 0), Spacing.s4)
        let banner: CGFloat = 48
        XCTAssertGreaterThanOrEqual(AlertChrome.bottomInset(bannerHeight: banner), banner + Spacing.s4 + Spacing.s4)
    }

    func test_showsNewestThree() {
        let center = AlertCenter()
        for text in ["one", "two", "three", "four"] {
            center.enqueue(item(text))
        }

        XCTAssertEqual(center.shown.map(\.text), ["four", "three", "two"])
        XCTAssertEqual(center.items.map(\.text), ["four", "three", "two", "one"])
    }

    func test_pushedOutUntimedAlertReturnsWhenASlotFrees() {
        let center = AlertCenter()
        for text in ["one", "two", "three", "four"] {
            center.enqueue(item(text, stays: true))
        }

        center.dismiss(center.shown[0].id)

        XCTAssertEqual(center.shown.map(\.text), ["three", "two", "one"])
    }

    func test_hiddenTimedAlertDoesNotExpire() async throws {
        let center = AlertCenter(autoDismissDelay: .milliseconds(20))
        center.enqueue(item("timed"))
        for text in ["a", "b", "c"] {
            center.enqueue(item(text, stays: true))
        }

        try await Task.sleep(for: .milliseconds(150))

        XCTAssertEqual(center.items.map(\.text), ["c", "b", "a", "timed"])
    }

    func test_timedAlertExpiresAfterShowing() async throws {
        let center = AlertCenter(autoDismissDelay: .milliseconds(20))
        center.enqueue(item("timed"))
        for text in ["a", "b", "c"] {
            center.enqueue(item(text, stays: true))
        }

        center.dismiss(center.shown[0].id)

        try await pollUntil { center.items.map(\.text) == ["b", "a"] }
    }

    func test_eachAlertIsAnnouncedOnce() {
        let center = AlertCenter()
        center.enqueue(item("first", stays: true))
        XCTAssertEqual(center.takeUnannounced().map(\.text), ["first"])

        center.enqueue(item("second", stays: true))

        XCTAssertEqual(center.takeUnannounced().map(\.text), ["second"])
        XCTAssertEqual(center.takeUnannounced().map(\.text), [])
    }

    func test_dismissRemovesOnlyThatAlert() {
        let center = AlertCenter()
        let first = item("First")
        center.enqueue(first)
        center.enqueue(item("Second"))

        center.dismiss(first.id)

        XCTAssertEqual(center.items.map(\.text), ["Second"])
    }
}
