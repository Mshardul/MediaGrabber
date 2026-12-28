import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class UserFacingJargonTests: XCTestCase {
    func testNamedSurfacesUsePlainWords() {
        let health = [ShieldStatus.down, .restarting, .missing].flatMap(toolTexts)
        let sentences = health + [
            AboutView.downloaderTitle,
            AboutView.mediaToolsTitle,
            ErrorClass.botCheck.presentation.sentence,
            ErrorClass.potProviderDown.presentation.sentence,
            AppModelDialogs.probeErrorMessage(for: .ytDlpMissing)
        ]
        XCTAssertEqual(health.count, 9)
        XCTAssertEqual(AboutView.downloaderTitle, "Downloader")
        XCTAssertEqual(AboutView.mediaToolsTitle, "Media tools")
        XCTAssertEqual(
            AppModelDialogs.probeErrorMessage(for: .ytDlpMissing),
            "MediaGrabber's downloader can't run. Reinstall MediaGrabber, then try again."
        )
        for sentence in sentences {
            let lower = sentence.lowercased()
            XCTAssertFalse(lower.contains("yt-dlp"), sentence)
            XCTAssertFalse(lower.contains("pipx"), sentence)
            XCTAssertFalse(lower.contains("ffmpeg"), sentence)
            XCTAssertFalse(lower.contains("shield"), sentence)
        }
    }

    private func toolTexts(_ status: ShieldStatus) -> [String] {
        let controller = HealthController()
        controller.update(
            snapshot: QueueSnapshot(
                jobs: [],
                revision: 1,
                queueHalt: nil,
                hostRateSummary: [:],
                isOnline: true,
                shieldStatus: status
            ),
            now: .now
        )
        controller.update(tools: .with(ytDlp: true, ffmpeg: true, ffprobe: true), canReplaceItself: true, now: .now)
        let chips = controller.chips.map(\.spokenLabel).filter { $0.hasPrefix("Tools") }
        return chips + controller.issues(in: .tools).flatMap { [$0.title, $0.sentence] }
    }
}
