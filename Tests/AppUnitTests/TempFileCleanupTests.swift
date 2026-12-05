import Foundation
@testable import MediaGrabber
import XCTest

final class TempFileCleanupTests: XCTestCase {
    func test_removesLeftoverPreparedInfoAndDiagnosticsFilesOnly() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("mg-cleanup-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let leftovers = [
            "mg-prepared-\(UUID().uuidString).info.json",
            TempFileCleanup.diagnosticsFilename
        ]
        let keepers = ["mg-prepared-note.txt", "other.json"]
        for name in leftovers + keepers {
            try Data("x".utf8).write(to: folder.appendingPathComponent(name))
        }

        TempFileCleanup.removeLeftovers(in: folder)

        let remaining = try FileManager.default.contentsOfDirectory(atPath: folder.path).sorted()
        XCTAssertEqual(remaining, keepers.sorted())
    }
}
