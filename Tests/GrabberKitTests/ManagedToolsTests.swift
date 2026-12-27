@testable import GrabberKit
import XCTest

final class ManagedToolsTests: XCTestCase {
    func test_paths_stayInsideTheBundle() {
        let tools = ManagedTools(resourceRoot: URL(fileURLWithPath: "/Apps/MediaGrabber.app/Contents/Resources"))
        XCTAssertEqual(tools.bundledYtDlp.lastPathComponent, "yt-dlp")
        XCTAssertTrue(tools.bundledYtDlp.path.contains("/Resources/Tools/"))
        XCTAssertTrue(tools.ffmpegURL.path.hasSuffix("/Resources/Tools/ffmpeg"))
        XCTAssertTrue(tools.ffprobeURL.path.hasSuffix("/Resources/Tools/ffprobe"))
        XCTAssertTrue(tools.nodeURL.path.hasSuffix("/Resources/Tools/node"))
        XCTAssertTrue(tools.shieldServer.path.hasSuffix("/Resources/Shield/server/build/main.js"))
        XCTAssertTrue(tools.shieldPlugin.path.hasSuffix("/Resources/Shield/plugin.zip"))
    }
}
