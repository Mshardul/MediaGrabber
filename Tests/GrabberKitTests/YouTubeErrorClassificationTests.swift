@testable import GrabberKit
import XCTest

final class YouTubeErrorClassificationTests: XCTestCase {
    private func classify(_ line: String) -> ErrorClass? {
        ProgressParser.classifyStderr(line)
    }

    func testBotCheckSignatures() {
        XCTAssertEqual(
            classify("ERROR: Sign in to confirm you're not a bot"),
            .botCheck
        )
        XCTAssertEqual(
            classify("ERROR: The page needs to be reloaded"),
            .botCheck
        )
        XCTAssertEqual(classify("ERROR: HTTP Error 403"), .forbidden)
    }

    func testAgeRestrictedStillWinsOverBotCheckPrefix() {
        XCTAssertEqual(
            classify("ERROR: Sign in to confirm your age"),
            .ageRestricted
        )
    }

    func testSabrGatedFromFixture() throws {
        let url = try XCTUnwrap(
            Bundle.module.url(forResource: "ytdlp-stderr-sabr", withExtension: "txt")
        )
        let stderr = try String(contentsOf: url, encoding: .utf8)
        XCTAssertEqual(classify(stderr), .sabrGated)
    }

    func testFormatsMissingFromFixture() throws {
        let url = try XCTUnwrap(
            Bundle.module.url(forResource: "ytdlp-stderr-formats-missing", withExtension: "txt")
        )
        let stderr = try String(contentsOf: url, encoding: .utf8)
        XCTAssertEqual(classify(stderr), .formatsMissing)
    }

    func testSabrBeatsFormatsMissingWhenBothPresent() {
        XCTAssertEqual(
            classify("ERROR: only images are available. requested format is not available"),
            .sabrGated
        )
    }

    func testPresentationSentencesAndActions() {
        XCTAssertEqual(
            ErrorClass.botCheck.presentation.sentence,
            "The site didn't accept this request. Wait a while or turn off any VPN, then try again."
        )
        XCTAssertEqual(
            ErrorClass.botCheck.presentation.offeredActions,
            [.retry]
        )
        XCTAssertEqual(
            ErrorClass.sabrGated.presentation.sentence,
            "The site isn't offering a downloadable video for this link. Try again later."
        )
        XCTAssertEqual(ErrorClass.sabrGated.presentation.offeredActions, [.retry])
        XCTAssertEqual(
            ErrorClass.formatsMissing.presentation.sentence,
            "The quality you picked isn't available. Grab the link again with another quality."
        )
        XCTAssertEqual(
            ErrorClass.formatsMissing.presentation.offeredActions,
            [.retry]
        )
        XCTAssertEqual(
            ErrorClass.potProviderDown.presentation.sentence,
            "This download couldn't be verified. Fix the check at the top of the window, then try again."
        )
        XCTAssertEqual(ErrorClass.potProviderDown.presentation.offeredActions, [.retry])
    }

    func testAutoRetryableYouTubeCases() {
        XCTAssertTrue(ErrorClass.botCheck.isAutoRetryable)
        XCTAssertTrue(ErrorClass.formatsMissing.isAutoRetryable)
        XCTAssertTrue(ErrorClass.sabrGated.isAutoRetryable)
        XCTAssertFalse(ErrorClass.potProviderDown.isAutoRetryable)
    }

    func testHostBlockedMapsToRateLimited() {
        XCTAssertEqual(DownloadEngine.errorClass(for: .hostBlocked), .rateLimited())
    }

    func testAudioOnlyVideoExitIsFormatsMissing() {
        XCTAssertEqual(
            DownloadEngine.resolvedExitClass(
                kind: .video(maxHeight: 1080),
                lastError: nil,
                sawAudioOnly: true
            ),
            .formatsMissing
        )
    }

    func testLocalToolFailureNotOverriddenByAudioOnly() {
        for failure in [ErrorClass.unfinishedFile, .mediaToolsUnavailable] {
            XCTAssertEqual(
                DownloadEngine.resolvedExitClass(
                    kind: .video(maxHeight: 1080),
                    lastError: failure,
                    sawAudioOnly: true
                ),
                failure
            )
        }
    }

    func testSabrGatedNotOverriddenByAudioOnly() {
        XCTAssertEqual(
            DownloadEngine.resolvedExitClass(
                kind: .video(maxHeight: 1080),
                lastError: .sabrGated,
                sawAudioOnly: true
            ),
            .sabrGated
        )
    }
}
