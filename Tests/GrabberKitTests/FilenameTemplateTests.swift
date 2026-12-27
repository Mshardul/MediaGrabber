@testable import GrabberKit
import XCTest

final class FilenameTemplateTests: XCTestCase {
    private func preview(_ template: String, uploader: String? = nil, uploadDate: String? = nil) -> String {
        let meta = MediaMetadata(
            title: "Why 1:30? A/B",
            durationSeconds: nil,
            isPlaylist: false,
            sourceURL: "https://youtube.com/watch?v=abc",
            extractor: "youtube",
            uploader: uploader,
            uploadDate: uploadDate
        )
        return FilenameTemplate.apply(template, metadata: meta, kind: .video(maxHeight: 720), audioLanguage: .original)
    }

    func test_channelAndDateComeFromTheVideo() {
        XCTAssertEqual(
            preview("%(upload_date>%Y-%m-%d)s %(uploader)s", uploader: "Rick", uploadDate: "20091025"),
            "2009-10-25 Rick"
        )
    }

    func test_titleSymbolsMatchTheSavedFile() {
        XCTAssertEqual(preview("%(title)s"), "Why 1_30\u{FF1F} A\u{29F8}B")
    }

    func test_aMissingFieldReadsAsTheDownloaderWritesIt() {
        XCTAssertEqual(preview("%(uploader)s %(upload_date)s"), "NA NA")
    }
}
