@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class AppModelDoubleClickTests: XCTestCase {
    private var suiteName = ""
    private var defaults = UserDefaults.standard
    private var folder: URL!
    private let opener = FakeMediaOpening()

    override func setUp() async throws {
        suiteName = "mg.open.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        folder = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("mg-open-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: folder)
    }

    private func file(_ name: String) throws -> URL {
        let url = folder.appendingPathComponent(name)
        try Data("x".utf8).write(to: url)
        return url
    }

    private func model(
        files: [URL],
        state: JobState = .completed,
        kind: DownloadKind = .video(maxHeight: 1080),
        isOn: Bool = true
    ) -> (AppModel, UUID) {
        let model = AppModelTestHelpers.makeModel(
            defaults: defaults,
            logDirectory: folder.appendingPathComponent("logs"),
            mediaOpener: opener
        )
        model.prefs.opensOnDoubleClick = isOn
        let job = AppModelTestHelpers.jobSnapshot(outputFiles: files, state: state, kind: kind)
        model.rowStore.apply(.snapshot(QueueSnapshot(
            jobs: [job], revision: 1, queueHalt: nil, hostRateSummary: [:], isOnline: true
        )))
        return (model, job.id)
    }

    func test_switchOff_opensNothing() async throws {
        let (model, id) = try model(files: [file("a.mp4")], isOn: false)
        await model.openFinishedRow(id)
        XCTAssertTrue(opener.opened.isEmpty)
    }

    func test_unfinishedRow_opensNothing() async throws {
        let (model, id) = try model(files: [file("a.mp4")], state: .running)
        await model.openFinishedRow(id)
        XCTAssertTrue(opener.opened.isEmpty)
    }

    func test_unsetPlayer_usesTheDefaultApp() async throws {
        let (model, id) = try model(files: [file("a.mp4")])
        await model.openFinishedRow(id)
        XCTAssertEqual(opener.opened.count, 1)
        XCTAssertNil(opener.opened.first?.application)
    }

    func test_videoAndAudioRowsUseTheirOwnPlayer() async throws {
        let (video, videoID) = try model(files: [file("a.mp4")])
        video.prefs.videoPlayerID = "video"
        video.prefs.audioPlayerID = "audio"
        await video.openFinishedRow(videoID)
        let (audio, audioID) = try model(files: [file("a.m4a")], kind: .audio(format: .m4a))
        await audio.openFinishedRow(audioID)
        XCTAssertEqual(opener.opened.map(\.application), [FakeMediaOpening.videoApp, FakeMediaOpening.audioApp])
    }

    func test_gonePlayer_opensInTheDefaultAppAndSaysSo() async throws {
        let (model, id) = try model(files: [file("a.mp4")])
        model.prefs.videoPlayerID = "removed"
        await model.openFinishedRow(id)
        XCTAssertNil(opener.opened.first?.application)
        XCTAssertEqual(
            model.alertCenter.items.map(\.text),
            ["The chosen player is gone, so the file opened in the default app."]
        )
    }

    func test_movedFile_showsTheFileMovedNotice() async {
        let (model, id) = model(files: [folder.appendingPathComponent("gone.mp4")])
        var asked: [String] = []
        model.askWithoutWindow = { request in
            asked.append(request.title)
            return true
        }
        await model.openFinishedRow(id)
        XCTAssertEqual(asked, ["File moved"])
        XCTAssertTrue(opener.opened.isEmpty)
    }

    func test_severalFiles_opensTheFirstThatExists() async throws {
        let present = try file("b.mp4")
        let (model, id) = model(files: [folder.appendingPathComponent("gone.mp4"), present])
        await model.openFinishedRow(id)
        XCTAssertEqual(opener.opened.map(\.file), [present])
    }

    func test_failedOpen_saysSo() async throws {
        let (model, id) = try model(files: [file("a.mp4")])
        opener.succeeds = false
        await model.openFinishedRow(id)
        XCTAssertEqual(model.alertCenter.items.map(\.text), ["Couldn't open that file."])
    }
}
