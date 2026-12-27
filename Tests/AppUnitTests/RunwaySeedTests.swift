@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

final class RunwaySeedTests: XCTestCase {
    private func prefs() -> Preferences {
        let defaults = UserDefaults(suiteName: "mg.seed.\(UUID().uuidString)") ?? .standard
        return Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads)
    }

    func test_fallsBackToDefaults() {
        let seed = runwaySeed(from: prefs())
        XCTAssertEqual(seed.mediaType, .video)
        XCTAssertEqual(seed.videoHeight, .max)
        XCTAssertEqual(seed.audioFormat, .m4a)
    }

    func test_aFixedDefaultBeatsTheLastChoice() {
        let stored = prefs()
        stored.defaultMediaType = .video
        stored.defaultVideoHeight = 720
        stored.lastMediaType = .audio
        stored.lastVideoHeight = 480
        stored.lastUsedDownloadFolder = URL(fileURLWithPath: "/tmp/elsewhere")
        let seed = runwaySeed(from: stored)
        XCTAssertEqual(seed.mediaType, .video)
        XCTAssertEqual(seed.videoHeight, 720)
        XCTAssertEqual(seed.downloadFolder, stored.defaultDownloadFolder)
    }

    func test_prefersLastSelected() {
        let stored = prefs()
        stored.lastMediaType = .audio
        stored.lastVideoHeight = .max
        stored.lastAudioFormat = .mp3
        let seed = runwaySeed(from: stored)
        XCTAssertEqual(seed.mediaType, .audio)
        XCTAssertEqual(seed.videoHeight, .max)
        XCTAssertEqual(seed.audioFormat, .mp3)
    }
}
