@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class RemovalAndNoticeTests: XCTestCase {
    func test_bulkRemovalCannotBeSilenced() {
        XCTAssertNil(AppModelDialogs.removeConfirmation(isBulk: true).suppressionKey)
        XCTAssertNotNil(AppModelDialogs.removeConfirmation().suppressionKey)
    }

    func test_resetBringsSilencedQuestionsBack() {
        let store = UserDefaultsSuppressionStore(defaults: TestLocations.settings())
        store.setSuppressed("remove-download")
        store.reset()
        XCTAssertFalse(store.isSuppressed("remove-download"))
    }

    func test_aWarningThatStaysIsNotDismissedByTime() async throws {
        let center = ToastCenter(autoDismissDelay: .milliseconds(1))
        center.enqueue(ToastItem(text: "stays", actionTitle: nil, action: nil, staysUntilClosed: true))
        center.enqueue(ToastItem(text: "goes", actionTitle: nil, action: nil))
        try await pollUntil { center.items.map(\.text) == ["stays"] }
    }

    func test_anUnsavableListShowsAStorageChip() {
        let health = HealthController()
        health.listCannotBeSaved = true
        XCTAssertEqual(health.chips.map(\.id), ["storage"])
    }
}
