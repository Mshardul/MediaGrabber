@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class LastCheckStoreTests: XCTestCase {
    func test_savedCheck_loadsBack() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "mg-last-check-\(UUID().uuidString)"))
        let store = LastCheckStore(defaults: defaults, log: LogWriter(directory: TestLocations.make().logs))
        let check = LastCheck(passed: true, date: Date(timeIntervalSince1970: 1_800_000_000))
        store.save(check)
        let loaded = await store.load()
        XCTAssertEqual(loaded, check)
    }

    func test_missingCheck_loadsNil() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "mg-last-check-\(UUID().uuidString)"))
        let store = LastCheckStore(defaults: defaults, log: LogWriter(directory: TestLocations.make().logs))
        let loaded = await store.load()
        XCTAssertNil(loaded)
    }

    func test_damagedCheck_loadsNilAndLogs() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "mg-last-check-\(UUID().uuidString)"))
        let logs = TestLocations.make().logs
        let store = LastCheckStore(defaults: defaults, log: LogWriter(directory: logs))
        defaults.set(Data("junk".utf8), forKey: LastCheckStore.key)
        let loaded = await store.load()
        XCTAssertNil(loaded)
        XCTAssertTrue(try AppModelTestHelpers.logContainsEvent("diagnostics.last_check_unreadable", in: logs))
    }
}
