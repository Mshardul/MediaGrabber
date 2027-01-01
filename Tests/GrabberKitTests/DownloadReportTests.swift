@testable import GrabberKit
import XCTest

final class DownloadReportTests: XCTestCase {
    func test_parsesSelectedPostAndFinishedLines() {
        let selected = #"MGSEL|{"title": "Clip", "id": "a1", "uploader": "Ann", "upload_date": "20260102", "#
            + #""extractor": "youtube", "duration": 61.6, "vcodec": "avc1.64001F", "acodec": "mp4a.40.2"}"#

        XCTAssertEqual(DownloadReport.parse(selected), .selected(
            MediaFields(
                title: "Clip", id: "a1", uploader: "Ann", uploadDate: "20260102",
                extractor: "youtube", durationSeconds: 62
            ),
            SelectedStreams(video: .codec("avc1.64001F"), audio: .codec("mp4a.40.2"))
        ))
        XCTAssertEqual(DownloadReport.parse("MGPOST|"), .postProcessing)
        XCTAssertEqual(
            DownloadReport.parse(#"MGFILE|{"filepath": "download.mp4"}"#),
            .finished(path: "download.mp4")
        )
        XCTAssertNil(DownloadReport.parse("MG|10|1.00MiB/s|00:10|100|1000"))
        XCTAssertNil(DownloadReport.parse("MGSEL|not json"))
    }

    func test_noneAndMissingCodecDiffer() {
        XCTAssertEqual(
            DownloadReport.parse(#"MGSEL|{"title": "Clip", "id": "a1", "vcodec": "none"}"#),
            .selected(
                MediaFields(title: "Clip", id: "a1"),
                SelectedStreams(video: .absent, audio: .unknown)
            )
        )
    }
}
