@testable import GrabberKit
import XCTest

final class FilenameTemplateTests: XCTestCase {
    private func render(
        _ template: String,
        title: String = "Why 1:30? A/B",
        uploader: String? = nil,
        uploadDate: String? = nil
    ) -> String {
        let fields = MediaFields(
            title: title, id: "abc", uploader: uploader, uploadDate: uploadDate, extractor: "youtube"
        )
        return FilenameTemplate.render(
            template, fields: fields, kind: .video(maxHeight: 720), audioLanguage: .original, fileExtension: "mp4"
        )
    }

    func test_channelAndDateComeFromTheVideo() {
        XCTAssertEqual(
            render("%(upload_date>%Y-%m-%d)s %(uploader)s", uploader: "Rick", uploadDate: "20091025"),
            "2009-10-25 Rick"
        )
    }

    func test_titleSymbolsMatchTheSavedFile() {
        XCTAssertEqual(render("%(title)s"), "Why 1_30\u{FF1F} A\u{29F8}B")
    }

    func test_aMissingFieldReadsAsTheDownloaderWritesIt() {
        XCTAssertEqual(render("%(uploader)s %(upload_date)s"), "NA NA")
    }

    func test_longTitleIsCutToTwoHundredFortyUTF16UnitsOnACharacterBoundary() {
        // Each of these is two UTF-16 units, so an odd budget must drop the whole character.
        let name = render("%(title)s.%(ext)s", title: String(repeating: "\u{1F600}", count: 300))

        XCTAssertEqual(name, String(repeating: "\u{1F600}", count: 118) + ".mp4")
        XCTAssertEqual(name.utf16.count, 240)
    }

    func test_suffixStillFits() {
        let name = render("%(title)s.%(ext)s", title: String(repeating: "a", count: 400))

        XCTAssertLessThanOrEqual(name.utf16.count + " (999)".utf16.count, 255)
        XCTAssertTrue(name.hasSuffix(".mp4"))
    }

    func test_slashInTitleIsNotAFolder() {
        XCTAssertFalse(render("%(title)s.%(ext)s", title: "a/b").contains("/"))
    }

    func test_leadingDotIsReplaced() {
        XCTAssertEqual(render("%(title)s.%(ext)s", title: "..hidden"), "_.hidden.mp4")
    }

    func test_emptyTitleBecomesTheID() {
        XCTAssertEqual(render("%(title)s.%(ext)s", title: " \u{7} "), "abc.mp4")
    }

    func test_formatFoldersAreKept() {
        XCTAssertEqual(
            render("%(uploader)s/%(title)s.%(ext)s", title: "Clip", uploader: "Rick"), "Rick/Clip.mp4"
        )
    }

    func test_unknownFieldIsInvalid() {
        XCTAssertFalse(FilenameTemplate.isValid("%(title)s %(view_count)s.%(ext)s"))
        XCTAssertFalse(FilenameTemplate.isValid("%(uploader)s.%(ext)s"))
        XCTAssertFalse(FilenameTemplate.isValid("%(title)s"))
        XCTAssertFalse(FilenameTemplate.isValid("/%(title)s.%(ext)s"))
        XCTAssertFalse(FilenameTemplate.isValid("../%(title)s.%(ext)s"))
        XCTAssertTrue(FilenameTemplate.isValid("%(uploader)s/%(upload_date>%Y-%m-%d)s %(id)s 100%.%(ext)s"))
    }

    func test_storedInvalidFormatFallsBackAndLogs() async throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("mg-name-log-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let log = LogWriter(directory: directory)

        let used = await FilenameTemplate.usable("%(view_count)s.%(ext)s", log: log)

        XCTAssertEqual(used, "%(title)s.%(ext)s")
        let written = try String(contentsOf: directory.appendingPathComponent("app.log"), encoding: .utf8)
        XCTAssertTrue(written.contains("filename.format_replaced"), written)
    }

    func test_aValidFormatIsUsedAsStored() async {
        let used = await FilenameTemplate.usable("%(id)s.%(ext)s", log: nil)

        XCTAssertEqual(used, "%(id)s.%(ext)s")
    }
}
