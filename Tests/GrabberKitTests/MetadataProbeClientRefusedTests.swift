@testable import GrabberKit
import TestSupport
import XCTest

final class MetadataProbeClientRefusedTests: XCTestCase {
    private let ytDlp = URL(fileURLWithPath: "/opt/homebrew/bin/yt-dlp")

    private func probe(stderr: String, url: String) async -> Result<MediaMetadata, MetadataError> {
        let runner = FakeProcessRunner()
        runner.script(.stderr(stderr, exitCode: 1), forPathEndingIn: "yt-dlp")
        return await MetadataProbe(ytDlpURL: ytDlp, runner: runner).probe(url)
    }

    func testYouTubeOfferingNoFormatsMeansTheClientWasRefused() async {
        let result = await probe(
            stderr: "ERROR: [youtube] 8pDeoLrDUUM: Requested format is not available. "
                + "Use --list-formats for a list of available formats",
            url: "https://www.youtube.com/watch?v=8pDeoLrDUUM"
        )
        XCTAssertEqual(result, .failure(.clientRefused))
    }

    func testYouTubeOnlyOfferingImagesMeansTheClientWasRefused() async {
        let result = await probe(
            stderr: "WARNING: Only images are available for download.\n"
                + "ERROR: [youtube] 8pDeoLrDUUM: Requested format is not available.",
            url: "https://www.youtube.com/watch?v=8pDeoLrDUUM"
        )
        XCTAssertEqual(result, .failure(.clientRefused))
    }

    func testAnotherSiteWithNoFormatsKeepsItsOwnError() async {
        let line = "ERROR: [vimeo] 1: Requested format is not available."
        let result = await probe(stderr: line, url: "https://vimeo.com/1")
        XCTAssertEqual(result, .failure(.unknown(raw: line)))
    }

    func testAWarningNeverDecidesTheFailure() async {
        let result = await probe(
            stderr: "WARNING: Unable to download thumbnail: HTTP Error 403: Forbidden\n"
                + "ERROR: [vimeo] 1: Something else broke",
            url: "https://vimeo.com/1"
        )
        XCTAssertEqual(result, .failure(.unknown(raw: "ERROR: [vimeo] 1: Something else broke")))
    }

    func testTheProbeKeepsWarningsSoTheLogCanShowThem() async throws {
        let runner = FakeProcessRunner()
        runner.script(.stdout(#"{"title":"Clip","_type":"video"}"#), forPathEndingIn: "yt-dlp")
        _ = await MetadataProbe(ytDlpURL: ytDlp, runner: runner).probe("https://x/y")
        XCTAssertFalse(try XCTUnwrap(runner.launches.last).arguments.contains("--no-warnings"))
    }
}
