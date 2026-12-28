import GrabberKit
@testable import MediaGrabber
import XCTest

final class HealthLevelTests: XCTestCase {
    func test_levels_orderByHarm() {
        XCTAssertEqual(HealthLevel.allCases.sorted(), [.healthy, .warning, .problem, .blocked])
        XCTAssertLessThan(HealthLevel.healthy, .warning)
        XCTAssertLessThan(HealthLevel.warning, .problem)
        XCTAssertLessThan(HealthLevel.problem, .blocked)
    }

    func test_eachLevelHasItsOwnDrawing() {
        XCTAssertEqual(HealthLevel.healthy.iconKind, .levelHealthy)
        XCTAssertEqual(HealthLevel.warning.iconKind, .levelWarning)
        XCTAssertEqual(HealthLevel.problem.iconKind, .levelProblem)
        XCTAssertEqual(HealthLevel.blocked.iconKind, .levelBlocked)
    }
}
