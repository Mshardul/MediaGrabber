@testable import GrabberKit
import XCTest

final class PlayerClientRotationTests: XCTestCase {
    func testTheDownloaderDefaultLeadsEvenWhenTheCatalogOmitsIt() {
        XCTAssertEqual(PlayerClientRotation.client(order: ["tv_simply", "web_embedded"], burned: []), "default")
    }

    func testFirstUnburnedClient() {
        XCTAssertEqual(
            PlayerClientRotation.client(order: ["tv_simply", "web_embedded"], burned: ["default"]),
            "tv_simply"
        )
        XCTAssertEqual(
            PlayerClientRotation.client(order: ["tv_simply", "web_embedded"], burned: ["default", "tv_simply"]),
            "web_embedded"
        )
    }

    func testExhaustedOrderUsesTheLastClient() {
        XCTAssertEqual(
            PlayerClientRotation.client(order: ["tv_simply"], burned: ["default", "tv_simply"]),
            "tv_simply"
        )
    }

    func testEmptyOrderUsesTheDownloaderDefault() {
        XCTAssertEqual(PlayerClientRotation.client(order: ["", " "], burned: []), "default")
        XCTAssertEqual(PlayerClientRotation.client(order: [], burned: ["default"]), "default")
    }

    func testSequenceKeepsCatalogOrderWithoutRepeats() {
        XCTAssertEqual(
            PlayerClientRotation.sequence(from: ["tv_simply", "default", "tv_simply", " web_embedded "]),
            ["default", "tv_simply", "web_embedded"]
        )
    }

    func testBundledOrder() {
        XCTAssertEqual(PlayerClientRotation.bundled, ["default", "tv_simply", "web_embedded"])
    }
}
