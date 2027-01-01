@testable import GrabberKit
import TestSupport
import XCTest

final class JobWorkFolderTests: XCTestCase {
    private let locations = TestLocations.make()
    private let destination = EngineFixture.scratchDestFolder()
    private let jobID = UUID()

    private func oneVolume(_: URL) -> NSObject? {
        NSNumber(value: 1)
    }

    private func separateVolumes(_ url: URL) -> NSObject? {
        NSNumber(value: url.path.hasPrefix(destination.path) ? 2 : 1)
    }

    func test_folderIsInApplicationSupportOnTheSameVolume() throws {
        let folder = try JobWorkFolder.prepare(
            jobID: jobID, destination: destination, locations: locations, volumeID: oneVolume
        )

        let root = locations.applicationSupport.appendingPathComponent("Working")
        XCTAssertEqual(folder.path, root.appendingPathComponent(jobID.uuidString).path)
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path))
        XCTAssertEqual(try root.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)
    }

    func test_folderIsInTheDestinationOnAnotherVolume() throws {
        let folder = try JobWorkFolder.prepare(
            jobID: jobID, destination: destination, locations: locations, volumeID: separateVolumes
        )

        XCTAssertEqual(folder.path, destination.path + "/.MediaGrabber/\(jobID.uuidString)")
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.path))
    }

    func test_folderIsRegistered() throws {
        let folder = try JobWorkFolder.prepare(jobID: jobID, destination: destination, locations: locations)

        XCTAssertEqual(try WorkFolderRegistry(locations: locations).entries()[jobID]?.path, folder.path)
    }

    private func files(_ names: [String]) throws -> URL {
        let folder = EngineFixture.scratchDestFolder()
        for name in names {
            try Data("x".utf8).write(to: folder.appendingPathComponent(name))
        }
        return folder
    }

    private func names(in folder: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
    }

    func test_halfConvertedAudioIsRemovedBeforeRelaunch() throws {
        let folder = try files(["download.webm", "download.mp3"])

        try JobWorkFolder.removeHalfConverted(in: folder, format: .mp3)

        XCTAssertEqual(try names(in: folder), ["download.webm"])
    }

    func test_convertedAudioWithoutSourceIsKept() throws {
        let folder = try files(["download.mp3", "download.webm.part", "download.info.json"])

        try JobWorkFolder.removeHalfConverted(in: folder, format: .mp3)

        XCTAssertEqual(try names(in: folder), ["download.info.json", "download.mp3", "download.webm.part"])
    }

    func test_missingDestinationCreatesNothing() {
        let missing = destination.appendingPathComponent("unplugged")

        XCTAssertThrowsError(
            try JobWorkFolder.prepare(jobID: jobID, destination: missing, locations: locations)
        ) { XCTAssertEqual($0 as? WorkFolderError, .destinationUnavailable) }
        XCTAssertFalse(FileManager.default.fileExists(atPath: missing.path))
    }
}
