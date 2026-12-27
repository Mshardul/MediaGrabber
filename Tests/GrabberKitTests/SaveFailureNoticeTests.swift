@testable import GrabberKit
import XCTest

final class SaveFailureNoticeTests: XCTestCase {
    func testDiskFullNamesTheDownloadList() {
        let error = NSError(domain: NSCocoaErrorDomain, code: NSFileWriteOutOfSpaceError)
        XCTAssertEqual(
            SaveFailureNotice.sentence(file: "queue.json", error: error),
            "The download list couldn't be saved because the disk is full. Free some space, then try again."
        )
    }

    func testNotPermittedNamesHistory() {
        let error = NSError(domain: NSCocoaErrorDomain, code: NSFileWriteNoPermissionError)
        XCTAssertEqual(
            SaveFailureNotice.sentence(file: "history.json", error: error),
            "Download history couldn't be saved because MediaGrabber isn't allowed to write to its app data. "
                + "Open Preferences, Advanced, App data, and allow writing to that folder."
        )
    }

    func testUnavailableNamesTheColumnLayout() {
        let error = NSError(domain: NSCocoaErrorDomain, code: NSFileNoSuchFileError)
        XCTAssertEqual(
            SaveFailureNotice.sentence(file: "columns.json", error: error),
            "The column layout couldn't be saved to MediaGrabber's app data. "
                + "Check your disk, then restart MediaGrabber."
        )
    }
}
