import Foundation
@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class AppModelUninstallTests: XCTestCase {
    func test_failedUninstall_saysSoAndRestartsTheApp() async throws {
        let locations = TestLocations.make()
        let parent = locations.applicationSupport.deletingLastPathComponent()
        try FileManager.default.createDirectory(
            at: locations.applicationSupport, withIntermediateDirectories: true
        )
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: parent.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: parent.path) }
        let model = AppModel(
            engine: FakeEngine(),
            prefs: Preferences(defaults: TestLocations.settings(), downloadsFolder: locations.downloads),
            log: LogWriter(directory: TestLocations.make().logs),
            locations: locations,
            defaults: TestLocations.settings(),
            suppression: UserDefaultsSuppressionStore(defaults: TestLocations.settings()),
            envProbe: FakeEnvironmentProbe(ready: true)
        )
        var relaunches = 0
        model.relaunchApp = { _ in relaunches += 1 }

        let uninstall = Task { await model.uninstall() }
        try await pollUntil { model.pendingConfirmation != nil }
        model.resolveConfirmation(true, suppressFutures: false)
        try await pollUntil { model.pendingConfirmation?.title == UninstallCopy.failedTitle }
        XCTAssertEqual(relaunches, 0)
        model.resolveConfirmation(true, suppressFutures: false)
        await uninstall.value

        XCTAssertEqual(relaunches, 1)
    }
}
