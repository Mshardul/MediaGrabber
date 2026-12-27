@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class ProbeMessageTests: XCTestCase {
    func test_eachCauseSaysItsOwnSentence() {
        let causes: [MetadataError] = [
            .badURL, .unsupported, .unavailable, .network, .ytDlpMissing, .cookieReadFailed,
            .passcodeRequired, .passcodeRejected, .rateLimited, .forbidden, .cancelled, .noVideos, .malformedOutput
        ]
        let sentences = causes.map { AppModelDialogs.probeErrorMessage(for: $0) }
        XCTAssertEqual(Set(sentences).count, causes.count)
        XCTAssertFalse(sentences.contains { $0.contains("Open setup") })
    }

    func test_tryAgainIsOfferedOnlyWhenItCouldHelp() {
        XCTAssertTrue(MetadataError.network.canRetry)
        XCTAssertTrue(MetadataError.rateLimited.canRetry)
        XCTAssertFalse(MetadataError.unsupported.canRetry)
        XCTAssertFalse(MetadataError.noVideos.canRetry)
    }
}
