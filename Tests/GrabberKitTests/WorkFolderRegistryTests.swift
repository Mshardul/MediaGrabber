@testable import GrabberKit
import TestSupport
import XCTest

final class WorkFolderRegistryTests: XCTestCase {
    private let locations = TestLocations.make()

    func test_entriesSurviveAndCanBeRemoved() throws {
        let kept = UUID()
        let dropped = UUID()
        let registry = WorkFolderRegistry(locations: locations)
        try registry.add(kept, URL(fileURLWithPath: "/a/kept"))
        try registry.add(dropped, URL(fileURLWithPath: "/a/dropped"))
        try registry.remove(dropped)

        let entries = try WorkFolderRegistry(locations: locations).entries()

        XCTAssertEqual(entries.mapValues(\.path), [kept: "/a/kept"])
    }

    func test_noFileIsAnEmptyRegistry() throws {
        XCTAssertTrue(try WorkFolderRegistry(locations: locations).entries().isEmpty)
    }

    func test_damagedFileThrows() throws {
        try FileManager.default.createDirectory(at: locations.applicationSupport, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: locations.applicationSupport.appendingPathComponent("workfolders.json"))
        let registry = WorkFolderRegistry(locations: locations)

        XCTAssertThrowsError(try registry.entries())
        XCTAssertThrowsError(try registry.add(UUID(), URL(fileURLWithPath: "/a")))
    }
}
