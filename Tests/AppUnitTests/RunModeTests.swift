import Foundation
@testable import MediaGrabber
import XCTest

@MainActor
final class RunModeTests: XCTestCase {
    func test_isUnitTestingDetectsConfigurationEnvironment() {
        XCTAssertTrue(RunMode.isUnitTesting(
            environment: ["XCTestConfigurationFilePath": "/tmp/tests.xctestconfiguration"],
            arguments: []
        ))
    }

    func test_isUnitTestingDetectsBundleEnvironment() {
        XCTAssertTrue(RunMode.isUnitTesting(
            environment: ["XCTestBundlePath": "/tmp/AppUnitTests.xctest"],
            arguments: []
        ))
    }

    func test_isUnitTestingDetectsBundleArgument() {
        XCTAssertTrue(RunMode.isUnitTesting(
            environment: [:],
            arguments: ["-XCTestBundlePath", "/tmp/AppUnitTests.xctest"]
        ))
        XCTAssertTrue(RunMode.isUnitTesting(
            environment: [:],
            arguments: ["-XCTestBundlePath=/tmp/AppUnitTests.xctest"]
        ))
    }

    func test_isUnitTestingIsFalseWithoutTestSignals() {
        XCTAssertFalse(RunMode.isUnitTesting(environment: ["PATH": "/usr/bin"], arguments: ["MediaGrabber"]))
    }

    func test_testHostIsDetectedAsUnitTesting() {
        XCTAssertTrue(RunMode.isUnitTesting)
    }

    func test_unitTestAppUsesTemporaryHomeAndIsolatedSettings() {
        let unit = MediaGrabberApp.unitTestApp()
        let temporary = FileManager.default.temporaryDirectory.path

        XCTAssertTrue(unit.model.locations.home.path.hasPrefix(temporary))
        XCTAssertNotNil(unit.model.locations.settingsDomain)
        XCTAssertTrue(unit.model.defaults !== UserDefaults.standard)
    }

    func test_unitTestAppStartsNoPersistenceOrUpdater() {
        let unit = MediaGrabberApp.unitTestApp()

        XCTAssertNil(unit.model.persistence)
        XCTAssertTrue(unit.model.appUpdating is IdleAppUpdating)
    }
}
