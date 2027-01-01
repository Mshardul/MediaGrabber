import GrabberKit
@testable import MediaGrabber
import XCTest

final class JobStateIconTests: XCTestCase {
    private let states: [JobState] = [
        .queued, .probing, .paused, .waitingForNetwork, .cooldown(until: .distantFuture),
        .completed, .cancelled, .failed(.unknown(raw: ""))
    ]

    func test_everyState_hasItsIcon() {
        XCTAssertEqual(states.map(\.iconKind), [
            .stateQueued, .stateProbing, .statePaused, .stateWaitingForNetwork, .stateCooldown,
            .stateCompleted, .stateCancelled, .stateFailed
        ])
    }

    func test_everyState_hasItsLabel() {
        XCTAssertEqual((states + [.running]).map(\.iconLabel), [
            "Queued", "Probing", "Paused", "Waiting for network", "Cooling down",
            "Saved", "Cancelled", "Failed", "Downloading"
        ])
    }

    @MainActor
    func test_statusCell_showsTheStateIcon_andASpinnerWhileRunning() {
        let cell = GridStatusCellView()
        cell.draw(.status(text: "Saved", state: .completed, remark: ""), tokens: .aurora)
        XCTAssertEqual(cell.cueIcon, .stateCompleted)
        cell.draw(.status(text: "Downloading", state: .running, remark: ""), tokens: .aurora)
        XCTAssertNil(cell.cueIcon)
    }
}
