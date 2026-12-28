@testable import MediaGrabber
import XCTest

final class PreferenceFieldCommitTests: XCTestCase {
    func testBlankCustomFilenameRevertsToTheSavedTemplate() {
        XCTAssertEqual(
            PreferenceFieldCommit.filename(draft: "   ", saved: "%(title)s.%(ext)s"),
            "%(title)s.%(ext)s"
        )
    }

    func testCustomFilenameKeepsATrimmedValue() {
        XCTAssertEqual(
            PreferenceFieldCommit.filename(draft: "  %(id)s.%(ext)s  ", saved: "%(title)s.%(ext)s"),
            "%(id)s.%(ext)s"
        )
    }

    func test_blankProxy_isAcceptedAsNone() {
        XCTAssertEqual(PreferenceFieldCommit.proxy(draft: "  "), .accepted(nil))
        XCTAssertEqual(
            PreferenceFieldCommit.proxy(draft: "  http://127.0.0.1:8080  "),
            .accepted("http://127.0.0.1:8080")
        )
    }

    func test_badProxy_isRejected() {
        XCTAssertEqual(
            PreferenceFieldCommit.proxy(draft: "proxy.local"),
            .rejected(reason: "That proxy address isn't valid.")
        )
    }

    func test_speedLimit_takesWholeNumbersInRange() {
        XCTAssertEqual(PreferenceFieldCommit.speedLimit(draft: "1"), .accepted(1))
        XCTAssertEqual(PreferenceFieldCommit.speedLimit(draft: " 100000 "), .accepted(100_000))
        let refused = FieldCommit<Int>.rejected(reason: "Speed limit must be a whole number from 1 to 100000.")
        for draft in ["0", "100001", "12.5", "abc", ""] {
            XCTAssertEqual(PreferenceFieldCommit.speedLimit(draft: draft), refused, draft)
        }
    }
}
