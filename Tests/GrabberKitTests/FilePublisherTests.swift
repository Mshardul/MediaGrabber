@testable import GrabberKit
import XCTest

final class FilePublisherTests: XCTestCase {
    private var folder: URL!

    override func setUp() {
        super.setUp()
        folder = EngineFixture.scratchDestFolder()
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: folder)
        super.tearDown()
    }

    @discardableResult
    private func file(_ name: String, _ text: String) throws -> URL {
        let url = folder.appendingPathComponent(name)
        try Data(text.utf8).write(to: url)
        return url
    }

    private func text(_ url: URL) throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }

    func test_exclusiveRefusesATakenNameAndLeavesIt() throws {
        let source = try file("download.mp4", "new")
        let taken = try file("Clip.mp4", "old")

        XCTAssertThrowsError(try FilePublisher().publish(source, to: taken, mode: .exclusive)) {
            XCTAssertEqual($0 as? PublishError, .nameTaken)
        }
        XCTAssertEqual(try text(taken), "old")
        XCTAssertEqual(try text(source), "new")
    }

    func test_replaceMovesTheOldFileToTheTrash() throws {
        let source = try file("download.mp4", "new")
        let taken = try file("Clip.mp4", "old")
        var trashed: [String] = []
        let publisher = FilePublisher(trash: { url in
            try trashed.append(String(contentsOf: url, encoding: .utf8))
            try FileManager.default.removeItem(at: url)
        })

        try publisher.publish(source, to: taken, mode: .replace)

        XCTAssertEqual(trashed, ["old"])
        XCTAssertEqual(try text(taken), "new")
    }

    func test_replaceWithoutATrashRenamesOverTheOldFile() throws {
        let source = try file("download.mp4", "new")
        let taken = try file("Clip.mp4", "old")
        let publisher = FilePublisher(
            trash: { _ in throw CocoaError(.featureUnsupported) }, hasTrash: { _ in false }
        )

        try publisher.publish(source, to: taken, mode: .replace)

        XCTAssertEqual(try text(taken), "new")
    }

    func test_replaceNeverOverwritesWhenTheQuestionPromisedTheTrash() throws {
        let source = try file("download.mp4", "new")
        let taken = try file("Clip.mp4", "old")
        let publisher = FilePublisher(
            trash: { _ in throw CocoaError(.featureUnsupported) }, hasTrash: { _ in true }
        )

        XCTAssertThrowsError(try publisher.publish(source, to: taken, mode: .replace))
        XCTAssertEqual(try text(taken), "old")
    }

    func test_anotherDriveIsCopiedToAndThenRenamed() throws {
        let source = try file("download.mp4", "new")
        let final = folder.appendingPathComponent("linked/Clip.mp4")
        let publisher = FilePublisher(sameVolume: { _, _ in false })

        try publisher.publish(source, to: final, mode: .exclusive)

        XCTAssertEqual(try text(final), "new")
        XCTAssertFalse(FileManager.default.fileExists(atPath: source.path))
        let left = try FileManager.default.contentsOfDirectory(atPath: final.deletingLastPathComponent().path)
        XCTAssertEqual(left, ["Clip.mp4"])
    }

    func test_anotherDriveStillRefusesATakenName() throws {
        let source = try file("download.mp4", "new")
        let taken = try file("Clip.mp4", "old")
        let publisher = FilePublisher(sameVolume: { _, _ in false })

        XCTAssertThrowsError(try publisher.publish(source, to: taken, mode: .exclusive))
        XCTAssertEqual(try text(taken), "old")
        XCTAssertEqual(try text(source), "new")
        XCTAssertEqual(
            try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted(), ["Clip.mp4", "download.mp4"]
        )
    }

    func test_replaceKeepsTheOldFileWhenTrashingItFails() throws {
        let source = try file("download.mp4", "new")
        let taken = try file("Clip.mp4", "old")
        let publisher = FilePublisher(trash: { _ in throw CocoaError(.fileWriteNoPermission) })

        XCTAssertThrowsError(try publisher.publish(source, to: taken, mode: .replace))
        XCTAssertEqual(try text(taken), "old")
        XCTAssertEqual(try text(source), "new")
    }

    func test_newNameNumbersBeforeTheExtension() throws {
        try file("Clip.mp4", "one")
        try file("Clip (2).mp4", "two")

        let name = FilePublisher().finalName(for: folder.appendingPathComponent("Clip.mp4"), mode: .newName)

        XCTAssertEqual(name.lastPathComponent, "Clip (3).mp4")
    }

    func test_aVolumeWithoutExclusiveRenameStillRefusesATakenName() throws {
        let publisher = FilePublisher(exclusiveRename: { _, _ in ENOTSUP })
        let source = try file("download.mp4", "new")
        let taken = try file("Clip.mp4", "old")

        XCTAssertThrowsError(try publisher.publish(source, to: taken, mode: .exclusive)) {
            XCTAssertEqual($0 as? PublishError, .nameTaken)
        }
        let free = folder.appendingPathComponent("Other.mp4")
        try publisher.publish(source, to: free, mode: .exclusive)
        XCTAssertEqual(try text(free), "new")
    }

    func test_subfoldersAreCreated() throws {
        let source = try file("download.mp4", "new")
        let final = folder.appendingPathComponent("Rick/2009/Clip.mp4")

        try FilePublisher().publish(source, to: final, mode: .exclusive)

        XCTAssertEqual(try text(final), "new")
    }
}
