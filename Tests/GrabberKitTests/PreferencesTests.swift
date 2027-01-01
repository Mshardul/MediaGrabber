@testable import GrabberKit
import TestSupport
import XCTest

final class PreferencesTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "mg.test.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    func test_defaults() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertNil(prefs.defaultVideoHeight)
        XCTAssertNil(prefs.defaultAudioFormat)
        XCTAssertEqual(prefs.startingVideoHeight, .max)
        XCTAssertEqual(prefs.startingAudioFormat, .m4a)
        XCTAssertEqual(prefs.filenameTemplate, "%(title)s.%(ext)s")
        XCTAssertEqual(prefs.maxAutoRetries, 5)
        XCTAssertFalse(prefs.verboseLogging)
        XCTAssertEqual(prefs.theme, .aurora)
        XCTAssertEqual(prefs.palette, .auroraMintIris)
        XCTAssertTrue(prefs.defaultDownloadFolder.path.hasSuffix("/Downloads"))
    }

    func test_setPersistsToDefaults() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.defaultVideoHeight = 720
        let reloaded = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertEqual(reloaded.defaultVideoHeight, 720)
    }

    func test_maxAutoRetriesClampedTo1through5() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.maxAutoRetries = 0
        XCTAssertEqual(prefs.maxAutoRetries, 1)
        prefs.maxAutoRetries = 9
        XCTAssertEqual(prefs.maxAutoRetries, 5)
    }

    func test_resetReturnsThirtyDays() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.unfinishedFileRetentionDays = 7
        XCTAssertEqual(prefs.unfinishedFileRetentionDays, 7)

        prefs.resetToDefaults()

        XCTAssertEqual(prefs.unfinishedFileRetentionDays, 30)
    }

    func test_ffmpegVersionMatchesThePin() throws {
        var root = URL(fileURLWithPath: #filePath)
        for _ in 0 ..< 3 {
            root.deleteLastPathComponent()
        }
        let lock = try String(contentsOf: root.appendingPathComponent("scripts/tools.lock"), encoding: .utf8)

        XCTAssertTrue(lock.contains("ffmpeg \(ManagedTools.ffmpegVersion) "))
    }

    func test_lastUsedDefaultsToDefaultDownloadFolder() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertEqual(prefs.lastUsedDownloadFolder, prefs.defaultDownloadFolder)
    }

    func test_renamedKeys_oldKeysIgnored() {
        defaults.set(480, forKey: "mg.defaultMaxHeight")
        XCTAssertEqual(
            Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads).startingVideoHeight,
            .max
        )
    }

    func test_newFieldDefaults() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertTrue(prefs.detectClipboardLinks)
        XCTAssertNil(prefs.proxyURL)
        XCTAssertFalse(prefs.forceIPv4)
        XCTAssertEqual(prefs.speedLimitKBps, 0)
        XCTAssertNil(prefs.lastVideoHeight)
        XCTAssertNil(prefs.lastMediaType)
        XCTAssertNil(prefs.lastAudioFormat)
        XCTAssertEqual(prefs.defaultAudioLanguagePolicy, .lastUsed)
        XCTAssertNil(prefs.lastAudioLanguage)
    }

    func test_proxyURL_trimAndEmptyToNil() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.proxyURL = "  "
        XCTAssertNil(Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads).proxyURL)
        prefs.proxyURL = " http://h:1 "
        XCTAssertEqual(
            Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads).proxyURL,
            "http://h:1"
        )
    }

    func test_turningLimitOnWithNoNumber_writes2000() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertFalse(prefs.isSpeedLimitOn)
        prefs.isSpeedLimitOn = true
        XCTAssertEqual(prefs.effectiveSpeedLimitKBps, 2000)
    }

    func test_turningLimitOff_keepsNumber_andEffectiveIsZero() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.speedLimitKBps = 500
        XCTAssertTrue(prefs.isSpeedLimitOn)
        prefs.isSpeedLimitOn = false
        XCTAssertEqual(prefs.speedLimitKBps, 500)
        XCTAssertEqual(prefs.effectiveSpeedLimitKBps, 0)
    }

    func test_speedLimitKBps_clamp() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.speedLimitKBps = -5
        XCTAssertEqual(prefs.speedLimitKBps, 0)
        prefs.speedLimitKBps = 999_999
        XCTAssertEqual(prefs.speedLimitKBps, 100_000)
    }

    func test_lastSelected_roundTripIncludingIntMax() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.lastVideoHeight = .max
        prefs.lastMediaType = .audio
        prefs.lastAudioFormat = .mp3
        let reloaded = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertEqual(reloaded.lastVideoHeight, .max)
        XCTAssertEqual(reloaded.lastMediaType, .audio)
        XCTAssertEqual(reloaded.lastAudioFormat, .mp3)
    }

    func test_cookiesFromBrowser_defaultsToNone() {
        XCTAssertEqual(
            Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads).cookiesFromBrowser,
            .none
        )
    }

    func test_cookiesFromBrowser_roundTripsFirefoxProfile() {
        Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
            .cookiesFromBrowser = .firefox(profile: "work")
        XCTAssertEqual(
            Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads).cookiesFromBrowser,
            .firefox(profile: "work")
        )
    }

    func test_cookiesFromBrowser_malformedData_decodesToNone() {
        defaults.set(Data("not json".utf8), forKey: "mg.cookiesFromBrowser")
        XCTAssertEqual(
            Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads).cookiesFromBrowser,
            .none
        )
    }

    func test_autoCheckAppUpdates_defaultsTrue() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertTrue(prefs.autoCheckAppUpdates)
    }

    func test_autoCheckAppUpdates_persists() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.autoCheckAppUpdates = false
        let reloaded = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertFalse(reloaded.autoCheckAppUpdates)
    }

    func test_resetToDefaults_resetsTheUpdateToggle() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.autoCheckAppUpdates = false
        prefs.resetToDefaults()
        XCTAssertTrue(prefs.autoCheckAppUpdates)
    }

    func test_resetToDefaults_clearsCookiesFromBrowser() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.cookiesFromBrowser = .safari
        prefs.resetToDefaults()
        XCTAssertEqual(prefs.cookiesFromBrowser, .none)
    }

    func test_resetToDefaults_restoresEveryField() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.defaultVideoHeight = 480
        prefs.theme = .tapeDeck
        prefs.palette = .tapeDeckC
        prefs.forceIPv4 = true
        prefs.proxyURL = "http://h:1"
        prefs.speedLimitKBps = 500
        prefs.detectClipboardLinks = false
        prefs.maxConcurrentDownloads = 6
        prefs.filenameTemplate = "%(id)s.%(ext)s"
        prefs.lastMediaType = .audio
        prefs.resetToDefaults()
        XCTAssertNil(prefs.defaultVideoHeight)
        XCTAssertEqual(prefs.theme, .aurora)
        XCTAssertEqual(prefs.palette, .auroraMintIris)
        XCTAssertFalse(prefs.forceIPv4)
        XCTAssertNil(prefs.proxyURL)
        XCTAssertEqual(prefs.speedLimitKBps, 0)
        XCTAssertTrue(prefs.detectClipboardLinks)
        XCTAssertEqual(prefs.maxConcurrentDownloads, 3)
        XCTAssertEqual(prefs.filenameTemplate, "%(title)s.%(ext)s")
        XCTAssertNil(prefs.lastMediaType)
    }

    func test_audioLanguage_roundTripAndReset() {
        let prefs = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        prefs.defaultAudioLanguagePolicy = .original
        prefs.lastAudioLanguage = .code("es")
        let reloaded = Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
        XCTAssertEqual(reloaded.defaultAudioLanguagePolicy, .original)
        XCTAssertEqual(reloaded.lastAudioLanguage, .code("es"))
        prefs.lastAudioLanguage = .original
        XCTAssertEqual(
            Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads).lastAudioLanguage,
            .original
        )
        prefs.resetToDefaults()
        XCTAssertEqual(prefs.defaultAudioLanguagePolicy, .lastUsed)
        XCTAssertNil(prefs.lastAudioLanguage)
    }
}
