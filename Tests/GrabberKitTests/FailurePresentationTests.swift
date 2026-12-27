@testable import GrabberKit
import XCTest

final class FailurePresentationTests: XCTestCase {
    private let cases: [ErrorClass] = [
        .rateLimited(), .geoBlocked, .private, .unavailable, .ageRestricted,
        .networkDown, .cookieReadFailed, .diskFull, .permissionDenied,
        .incomplete, .depMissing, .botCheck, .sabrGated, .formatsMissing,
        .potProviderDown, .forbidden, .accessDenied, .passcodeRequired, .passcodeRejected, .unknown(raw: "ERROR: boom")
    ]

    func test_passcodeClassesOfferEnterPasscodeAndRestart() {
        XCTAssertEqual(
            ErrorClass.passcodeRequired.presentation.sentence,
            "This recording needs a passcode. Choose Enter passcode."
        )
        XCTAssertEqual(
            ErrorClass.passcodeRejected.presentation.sentence,
            "That passcode didn't work. Choose Enter passcode to try again."
        )
        for errorClass in [ErrorClass.passcodeRequired, .passcodeRejected] {
            XCTAssertFalse(errorClass.isAutoRetryable, "\(errorClass)")
            XCTAssertEqual(errorClass.presentation.offeredActions, [.enterPasscode, .retry], "\(errorClass)")
        }
    }

    func test_everyCaseHasANonEmptySentence() {
        for errorClass in cases {
            XCTAssertFalse(errorClass.presentation.sentence.isEmpty, "\(errorClass)")
        }
    }

    func test_unknownSentenceHidesTheRawText() {
        XCTAssertEqual(
            ErrorClass.unknown(raw: "ERROR: boom").presentation.sentence,
            "This download failed for an unknown reason. Restart it, or open Log for the details."
        )
    }

    func test_refusalsAndAccessProblemsNameDifferentCauses() {
        XCTAssertEqual(ErrorSignatures.firstMatch(in: "ERROR: HTTP Error 403: Forbidden"), .forbidden)
        XCTAssertEqual(
            ErrorSignatures.firstMatch(in: "ERROR: unable to open for writing: [Errno 13] Permission denied"),
            .permissionDenied
        )
        XCTAssertEqual(ErrorSignatures.firstMatch(in: "ERROR: [Errno 1] Operation not permitted"), .accessDenied)
    }

    func test_offeredActionsMatchSpec() {
        XCTAssertEqual(ErrorClass.rateLimited().presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.geoBlocked.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.private.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.unavailable.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.ageRestricted.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.depMissing.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.networkDown.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.cookieReadFailed.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.diskFull.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.permissionDenied.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.incomplete.presentation.offeredActions, [.retry])
        XCTAssertEqual(ErrorClass.unknown(raw: "x").presentation.offeredActions, [.retry])
    }

    func test_noClassOffersSignInFromClassAlone() {
        for errorClass in cases {
            XCTAssertFalse(errorClass.presentation.offeredActions.contains(.retryWithCookies), "\(errorClass)")
        }
    }

    func test_botCheckSentenceNeverMentionsCookies() {
        XCTAssertFalse(ErrorClass.botCheck.presentation.sentence.lowercased().contains("cookie"))
    }

    func test_isAutoRetryableIsASubsetOfClassesOfferingRetry() {
        let retryable = cases.filter(\.isAutoRetryable)
        XCTAssertEqual(
            Set(retryable.map(\.key)),
            [
                "rate_limited", "network_down", "incomplete", "unknown", "bot_check", "forbidden", "sabr_gated",
                "formats_missing"
            ]
        )
        for errorClass in retryable {
            XCTAssertTrue(errorClass.presentation.offeredActions.contains(.retry), "\(errorClass)")
        }
    }
}
