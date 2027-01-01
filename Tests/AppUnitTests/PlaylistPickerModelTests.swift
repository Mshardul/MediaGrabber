@testable import GrabberKit
@testable import MediaGrabber
import XCTest

final class PlaylistPickerModelTests: XCTestCase {
    func test_init_checksAllEntriesExceptWarnedRows() {
        let model = PlaylistPickerModel(
            dump: dump(),
            existing: [
                (url: "https://example.com/tide", completed: false),
                (url: "https://example.com/drift", completed: true)
            ],
            showPlaylistBanner: true
        )

        XCTAssertEqual(model.checked, [1])
        XCTAssertEqual(model.warnings[2], .inQueue)
        XCTAssertEqual(model.warnings[3], .alreadySaved)
        XCTAssertTrue(model.showPlaylistBanner)
        XCTAssertEqual(model.filter, "")
    }

    func test_init_handlesDuplicateExistingURLsAndPrefersCompletedWarning() {
        let model = PlaylistPickerModel(
            dump: dump(),
            existing: [
                (url: "https://example.com/tide", completed: false),
                (url: "https://example.com/tide", completed: true)
            ],
            showPlaylistBanner: false
        )

        XCTAssertEqual(model.warnings[2], .alreadySaved)
        XCTAssertFalse(model.checked.contains(2))
    }

    func test_selectAllFiltered_checksOnlyMatchingTitleRows() {
        var model = PlaylistPickerModel(
            dump: dump(),
            existing: [(url: "https://example.com/tide", completed: false)],
            showPlaylistBanner: false
        )
        model.checked = []
        model.filter = "Tide"

        model.selectAllFiltered()

        XCTAssertEqual(model.checked, [2])
    }

    func test_selectNoneFiltered_unchecksOnlyMatchingTitleRows() {
        var model = PlaylistPickerModel(
            dump: dump(),
            existing: [],
            showPlaylistBanner: false
        )
        model.filter = "tide"

        model.selectNoneFiltered()

        XCTAssertEqual(model.checked, [1, 3])
    }

    func test_footerLine_omitsOverlapWhenNoCheckedWarningAndSkipsUnknownDuration() {
        var model = PlaylistPickerModel(
            dump: dump(),
            existing: [(url: "https://example.com/tide", completed: false)],
            showPlaylistBanner: false
        )
        model.checked = [1, 3]

        XCTAssertEqual(model.durationSum, 3661)
        XCTAssertEqual(model.footerLine, "2 of 3 selected · ≈ 1:01:01")
    }

    func test_footerLine_countsOnlyQueuedNotAlreadySaved() {
        var model = PlaylistPickerModel(
            dump: dump(),
            existing: [
                (url: "https://example.com/tide", completed: false),
                (url: "https://example.com/drift", completed: true)
            ],
            showPlaylistBanner: false
        )
        model.checked = [1, 2, 3]

        XCTAssertEqual(model.overlapCount, 1)
        XCTAssertEqual(model.footerLine, "3 of 3 selected · 1 already in queue · ≈ 1:01:01")
    }

    private func listed(
        in folder: URL,
        template: String = "%(title)s.%(ext)s"
    ) -> [ListedVideo] {
        dump().entries.map { entry in
            let request = DownloadRequest(
                url: entry.watchURL, destFolder: folder, kind: .video(maxHeight: 1080), container: "mp4",
                filenameTemplate: template
            )
            return ListedVideo(index: entry.playlistIndex, title: entry.title, request: request)
        }
    }

    private func folderHolding(_ name: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("x".utf8).write(to: folder.appendingPathComponent(name))
        return folder
    }

    func test_marksVideosWhoseFileExists() async throws {
        let folder = try folderHolding("Moon Tide.mp4")

        let here = await PlaylistPickerModel.filesHere(listed(in: folder))

        XCTAssertEqual(here, [2])
    }

    func test_formatNeedingUploaderMarksNothing() async throws {
        let folder = try folderHolding("Moon Tide.mp4")

        let here = await PlaylistPickerModel.filesHere(
            listed(in: folder, template: "%(uploader)s %(title)s.%(ext)s")
        )

        XCTAssertTrue(here.isEmpty)
    }

    func test_choiceAppliesOnlyToMarkedVideos() {
        var model = PlaylistPickerModel(dump: dump(), existing: [], showPlaylistBanner: false)
        model.filesHere = [2]
        model.filesHereChoice = .replace

        XCTAssertEqual(model.nameChoice(for: 2), .replace)
        XCTAssertNil(model.nameChoice(for: 1))
    }

    func test_skipChoiceLeavesMarkedVideosOut() {
        var model = PlaylistPickerModel(dump: dump(), existing: [], showPlaylistBanner: false)
        model.filesHere = [2]
        model.filesHereChoice = .skip

        XCTAssertEqual(model.submitted, [1, 3])
    }

    func test_noControlWhenNothingCheckedIsMarked() {
        var model = PlaylistPickerModel(dump: dump(), existing: [], showPlaylistBanner: false)
        model.filesHere = [2]
        XCTAssertTrue(model.showsFilesHereChoice)

        model.checked.remove(2)

        XCTAssertFalse(model.showsFilesHereChoice)
    }

    private func dump() -> PlaylistDump {
        PlaylistDump(
            title: "Playlist",
            uploader: "Uploader",
            sourceURL: "https://example.com/playlist",
            entries: [
                entry(index: 1, title: "Still Water", durationSeconds: 3600),
                entry(index: 2, title: "Moon Tide", durationSeconds: nil),
                entry(index: 3, title: "Night Drift", durationSeconds: 61)
            ]
        )
    }

    private func entry(
        index: Int,
        title: String,
        durationSeconds: Int?
    ) -> PlaylistEntry {
        PlaylistEntry(
            watchURL: "https://example.com/\(title.split(separator: " ").last!.lowercased())",
            title: title,
            durationSeconds: durationSeconds,
            thumbnailURL: nil,
            extractor: "Example",
            playlistIndex: index
        )
    }
}
