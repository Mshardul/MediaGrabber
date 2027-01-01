@testable import GrabberKit
import XCTest

final class FailurePresentationTests: XCTestCase {
    private let cases: [ErrorClass] = [
        .rateLimited(), .geoBlocked, .private, .unavailable, .ageRestricted,
        .networkDown, .cookieReadFailed, .diskFull, .permissionDenied,
        .incomplete, .depMissing, .botCheck, .sabrGated, .formatsMissing,
        .potProviderDown, .forbidden, .accessDenied, .passcodeRequired, .passcodeRejected,
        .mediaToolsUnavailable, .unfinishedFile, .fileCheckFailed, .nameTooLong, .destinationUnavailable,
        .unknown(raw: "ERROR: boom")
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

    func test_eachProblemHasItsOneAgreedSentence() {
        let agreed: [String: String] = [
            "bot_check": "The site didn't accept this request. Wait a while or turn off any VPN, then try again.",
            "pot_provider_down": "This download couldn't be verified. Fix the check at the top of the window, "
                + "then try again.",
            "private": "This video is private. It needs a browser sign-in with access, then try again.",
            "age_restricted": "This video is age-restricted. It needs a browser sign-in that can watch it, "
                + "then try again.",
            "unavailable": "This video is no longer available. Open it in your browser to check.",
            "geo_blocked": "This video isn't available in your region. Open it in your browser to check.",
            "rate_limited": "The site is limiting requests. Wait a while, then try again.",
            "forbidden": "The site refused this request. Try again, or open the link in your browser.",
            "sabr_gated": "The site isn't offering a downloadable video for this link. Try again later.",
            "network_down": "No internet connection. Check it, then try again.",
            "cookie_read_failed": "Couldn't read your browser's sign-in. Close the browser, then try again.",
            "dep_missing": "MediaGrabber's downloader can't run. Reinstall MediaGrabber, then try again.",
            "passcode_required": "This recording needs a passcode. Choose Enter passcode.",
            "passcode_rejected": "That passcode didn't work. Choose Enter passcode to try again.",
            "unknown": "Something went wrong for an unknown reason. Try again, or open the link in your browser.",
            "formats_missing": "The quality you picked isn't available. Grab the link again with another quality.",
            "disk_full": "The disk is full. Free some space, then try again.",
            "permission_denied": "The download folder isn't writable. Allow writing to it, then try again.",
            "access_denied": "macOS refused access to a file. Try again, or open Log for the details.",
            "incomplete": "The download kept ending early. Check your connection, then try again.",
            "media_tools_unavailable": "MediaGrabber's media tools couldn't be used. Reinstall MediaGrabber, "
                + "then try again.",
            "unfinished_file": "The download didn't finish as one playable file. Try again.",
            "file_check_failed": "The saved file couldn't be checked. Try again.",
            "name_too_long": "The file name is too long for this folder. Choose a shorter file name format, "
                + "then try again.",
            "destination_unavailable": "The download folder isn't available. Reconnect its drive, then try again."
        ]
        XCTAssertEqual(Set(cases.map(\.key)), Set(agreed.keys))
        for errorClass in cases {
            XCTAssertEqual(errorClass.presentation.sentence, agreed[errorClass.key], errorClass.key)
        }
    }

    func test_onlyAStoppedOrMissingYouTubeCheckTurnsARefusalIntoACheckProblem() {
        for status in [ShieldStatus.down, .missing] {
            XCTAssertEqual(ErrorClass.botCheck.shown(isYouTube: true, shieldStatus: status), .potProviderDown)
            XCTAssertEqual(ErrorClass.botCheck.shown(isYouTube: false, shieldStatus: status), .botCheck)
            XCTAssertEqual(ErrorClass.private.shown(isYouTube: true, shieldStatus: status), .private)
        }
        for status in [ShieldStatus.running(port: 1), .restarting] {
            XCTAssertEqual(ErrorClass.botCheck.shown(isYouTube: true, shieldStatus: status), .botCheck)
        }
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
