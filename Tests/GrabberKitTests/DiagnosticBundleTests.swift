import Foundation
@testable import GrabberKit
import XCTest

final class DiagnosticBundleTests: XCTestCase {
    private func bytes(_ needle: String, in data: Data) -> Bool {
        data.range(of: Data(needle.utf8)) != nil
    }

    func testBuildsAZipNamingEveryEntry() {
        let entries = DiagnosticBundle.entries(appLogTail: "app", jobLog: "job", report: "report")
        let data = DiagnosticBundle.archive(entries, date: Date())
        XCTAssertEqual(data.prefix(4), Data([0x50, 0x4B, 0x03, 0x04]))
        XCTAssertEqual(entries.map(\.name), ["app-log-tail.txt", "report.txt", "job-log.txt"])
        XCTAssertTrue(entries.allSatisfy { bytes($0.name, in: data) })
    }

    func testLeavesOutEmptyLogs() {
        let entries = DiagnosticBundle.entries(appLogTail: "", jobLog: nil, report: "report")
        XCTAssertEqual(entries.map(\.name), ["report.txt"])
    }

    func testRedactsBeforeZipping() {
        let entries = DiagnosticBundle.entries(
            appLogTail: "saved to /Users/alice/Downloads/video.mp4",
            jobLog: nil,
            report: "report"
        )
        XCTAssertFalse(bytes("/Users/alice", in: DiagnosticBundle.archive(entries, date: Date())))
    }

    func testStampsFilesWithTheGivenTime() throws {
        let parts = DateComponents(year: 2026, month: 12, day: 29, hour: 13, minute: 30, second: 10)
        let date = try XCTUnwrap(Calendar(identifier: .gregorian).date(from: parts))
        let data = DiagnosticBundle.archive(
            DiagnosticBundle.entries(appLogTail: "", jobLog: nil, report: "r"),
            date: date
        )
        // Time then date, little-endian, at offset 10 of the first file header.
        XCTAssertEqual(Array(data[10 ..< 14]), [0xC5, 0x6B, 0x9D, 0x5D])
    }
}
