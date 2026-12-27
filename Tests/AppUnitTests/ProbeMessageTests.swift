@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class ProbeMessageTests: XCTestCase {
    func test_eachCauseSaysItsOwnSentence() {
        let causes: [MetadataError] = [
            .badURL, .unsupported, .unavailable, .geoBlocked, .network, .ytDlpMissing, .cookieReadFailed,
            .passcodeRequired, .passcodeRejected, .rateLimited, .forbidden, .cancelled, .noVideos, .malformedOutput,
            .botCheck
        ]
        let sentences = causes.map { AppModelDialogs.probeErrorMessage(for: $0) }
        XCTAssertEqual(Set(sentences).count, causes.count)
        XCTAssertFalse(sentences.contains { $0.contains("Open setup") })
    }

    func test_pasteFieldSaysWhatAFailedRowSays() {
        let pairs: [(MetadataError, ErrorClass)] = [
            (.botCheck, .botCheck), (.clientRefused, .sabrGated), (.private, .private),
            (.ageRestricted, .ageRestricted), (.unavailable, .unavailable), (.geoBlocked, .geoBlocked),
            (.rateLimited, .rateLimited()), (.forbidden, .forbidden), (.network, .networkDown),
            (.cookieReadFailed, .cookieReadFailed), (.ytDlpMissing, .depMissing), (.launchFailed, .depMissing),
            (.passcodeRequired, .passcodeRequired), (.passcodeRejected, .passcodeRejected),
            (.malformedOutput, .unknown(raw: "")), (.unknown(raw: "boom"), .unknown(raw: ""))
        ]
        for (error, errorClass) in pairs {
            XCTAssertEqual(
                AppModelDialogs.probeErrorMessage(for: error, shieldStatus: .running(port: 1), isYouTube: true),
                errorClass.presentation.sentence,
                "\(error)"
            )
        }
    }

    func test_refusedYouTubeLinkWithNoWorkingCheck_pointsAtTheCheck() {
        for status in [ShieldStatus.down, .missing] {
            XCTAssertEqual(
                AppModelDialogs.probeErrorMessage(for: .botCheck, shieldStatus: status, isYouTube: true),
                ErrorClass.potProviderDown.presentation.sentence
            )
        }
    }

    func test_coolingSiteShowsTheRemainingTime() {
        let now = Date(timeIntervalSince1970: 60)
        let state = RateState.cooldown(until: Date(timeIntervalSince1970: 125), strikes: 1)
        XCTAssertEqual(
            AppModelDialogs.probeErrorMessage(for: .hostBlocked, hostRate: state, now: now),
            "This site is cooling down. Try again in 1:05."
        )
    }

    func test_pausedSitePointsAtRetryNow() {
        let state = RateState.circuitOpen(since: Date(timeIntervalSince1970: 0), strikes: 4)
        XCTAssertEqual(
            AppModelDialogs.probeErrorMessage(for: .hostBlocked, hostRate: state, now: Date()),
            "This site is paused. Choose Retry now to continue."
        )
    }

    func test_restartActionKeepsItsName() {
        XCTAssertEqual(RowAction.retry.accessibilityLabel, "Restart")
    }

    func test_tryAgainIsOfferedOnlyWhenItCouldHelp() {
        XCTAssertTrue(MetadataError.network.canRetry)
        XCTAssertTrue(MetadataError.rateLimited.canRetry)
        XCTAssertFalse(MetadataError.unsupported.canRetry)
        XCTAssertFalse(MetadataError.noVideos.canRetry)
    }
}
