import GrabberKit
import XCTest

final class HealthTrackerTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 0)

    private func issues(_ change: (inout HealthInputs) -> Void) -> [HealthIssue] {
        var inputs = HealthInputs()
        change(&inputs)
        return HealthIssueBuilder.issues(for: inputs) { $0.canonical }
    }

    func test_ordersBySeverityThenNewest() {
        var tracker = HealthTracker()
        _ = tracker.update(issues { $0.canReplaceItself = false }, at: start)
        _ = tracker.update(
            issues {
                $0.canReplaceItself = false
                $0.shield = .restarting
                $0.isOnline = false
            },
            at: start.addingTimeInterval(1)
        )
        XCTAssertEqual(tracker.issues.map(\.id), [.offline, .checkRestarting, .cannotUpdateHere])
        XCTAssertEqual(tracker.issues(in: .tools).map(\.id), [.checkRestarting, .cannotUpdateHere])
        XCTAssertEqual(tracker.level(of: .connection), .blocked)
        XCTAssertEqual(tracker.level(of: .tools), .warning)
    }

    func test_severityOutranksBothNewnessAndBuilderOrder() {
        var tracker = HealthTracker()
        let unsaved = URL(fileURLWithPath: "/list.json")
        _ = tracker.update(issues { $0.unsavedListFile = unsaved }, at: start)
        _ = tracker.update(
            issues {
                $0.unsavedListFile = unsaved
                $0.canReplaceItself = false
            },
            at: start.addingTimeInterval(1)
        )
        XCTAssertEqual(tracker.issues.map(\.id), [.listNotSaved, .cannotUpdateHere])
    }

    func test_reportsAppearedAndCleared() {
        var tracker = HealthTracker()
        let first = tracker.update(issues { $0.isOnline = false }, at: start)
        XCTAssertEqual(first.appeared.map(\.id), [.offline])
        XCTAssertEqual(first.cleared, [])

        let second = tracker.update(issues { $0.shield = .down }, at: start.addingTimeInterval(1))
        XCTAssertEqual(second.appeared.map(\.id), [.checkStopped])
        XCTAssertEqual(second.cleared, [.offline])

        let third = tracker.update(issues { $0.isOnline = false }, at: start.addingTimeInterval(2))
        XCTAssertEqual(third.appeared.map(\.id), [.offline])
        XCTAssertEqual(third.cleared, [.checkStopped])
    }

    func test_sameIdentityKeepsFirstSeenWhenWordingChanges() {
        var tracker = HealthTracker()
        _ = tracker.update(issues { $0.shield = .missing }, at: start)
        let unsaved = URL(fileURLWithPath: "/list.json")
        _ = tracker.update(
            issues {
                $0.shield = .missing
                $0.unsavedListFile = unsaved
            },
            at: start.addingTimeInterval(1)
        )
        let change = tracker.update(
            issues {
                $0.shield = .missing
                $0.unsavedListFile = unsaved
                $0.tools = EnvironmentReport(
                    ytDlp: ToolInfo(path: unsaved, version: "1"),
                    ffmpeg: ToolInfo(path: unsaved, version: "1")
                )
            },
            at: start.addingTimeInterval(2)
        )
        XCTAssertEqual(change.appeared, [])
        XCTAssertEqual(change.cleared, [])
        XCTAssertEqual(tracker.issues.map(\.id), [.listNotSaved, .damagedCopy])
        XCTAssertEqual(
            tracker.issues.last?.sentence,
            "The file checker and the YouTube check are missing. "
                + "Finished files can't be checked, and YouTube downloads may fail."
        )
    }

    func test_levelOfEmptyCategoryIsHealthy() {
        let tracker = HealthTracker()
        for category in HealthCategory.allCases {
            XCTAssertEqual(tracker.level(of: category), .healthy)
        }
    }
}
