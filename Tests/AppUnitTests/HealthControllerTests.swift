@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class HealthControllerTests: XCTestCase {
    private func snapshot(
        online: Bool,
        summary: [RateHost: HostRateDisplayState],
        shield: ShieldStatus = .missing
    ) -> QueueSnapshot {
        QueueSnapshot(
            jobs: [],
            revision: 1,
            queueHalt: nil,
            hostRateSummary: summary,
            isOnline: online,
            shieldStatus: shield
        )
    }

    func testShieldMissingIsFirstChipOfferingSetUp() {
        let controller = HealthController()
        controller.update(snapshot: snapshot(online: true, summary: [:]), now: .now)
        XCTAssertEqual(controller.chips[0].id, "shield")
        XCTAssertEqual(controller.chips[0].label, "YouTube check · not set up")
        XCTAssertEqual(controller.chips[0].interaction, .setUp)
        XCTAssertEqual(controller.chips[0].dot, .attention)
        XCTAssertEqual(controller.chips[1].label, "online")
    }

    func testShieldRunningIsFirstChipOk() {
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [:], shield: .running(port: 4416)),
            now: .now
        )
        XCTAssertEqual(controller.chips[0].label, "YouTube check · on")
        XCTAssertEqual(controller.chips[0].dot, .ok)
        XCTAssertEqual(controller.chips[0].interaction, .none)
        XCTAssertEqual(controller.chips[1].label, "online")
    }

    func testOnlineChipAlwaysPresent() {
        let controller = HealthController()
        controller.update(snapshot: snapshot(online: true, summary: [:]), now: .now)
        XCTAssertEqual(controller.chips.count, 2)
        XCTAssertEqual(controller.chips[1].label, "online")
    }

    func testOfflineChipLabel() {
        let controller = HealthController()
        controller.update(snapshot: snapshot(online: false, summary: [:]), now: .now)
        XCTAssertEqual(controller.chips[1].label, "offline")
    }

    func testCooldownChipCarriesDeadlineAsData() {
        let yt = RateHost(urlString: "https://youtube.com/x")
        let now = Date(timeIntervalSince1970: 1000)
        let summary = [yt: HostRateDisplayState(
            state: .cooldown(until: now.addingTimeInterval(134), strikes: 1),
            lastErrorKey: "rate_limited",
            concurrencyReducedToOne: true
        )]
        let controller = HealthController()
        controller.update(snapshot: snapshot(online: true, summary: summary), now: now)
        XCTAssertEqual(controller.chips.count, 3)
        let cooldown = controller.chips[2]
        XCTAssertEqual(cooldown.label, "YouTube")
        XCTAssertEqual(cooldown.countdownUntil, now.addingTimeInterval(134))
        XCTAssertEqual(cooldown.interaction, .popover(.hostRate))
    }

    func testMultipleHostsCollapseToOneChip() {
        let youtube = RateHost(urlString: "https://youtube.com/x")
        let vimeo = RateHost(urlString: "https://vimeo.com/1")
        let now = Date(timeIntervalSince1970: 1000)
        let display = HostRateDisplayState(
            state: .cooldown(until: now.addingTimeInterval(60), strikes: 1),
            lastErrorKey: nil,
            concurrencyReducedToOne: false
        )
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [youtube: display, vimeo: display]),
            now: now
        )
        XCTAssertEqual(controller.chips.count, 3)
        XCTAssertEqual(controller.chips[2].label, "2 sites cooling down")
    }

    func testMultipleHostsAllPausedShowsPausedLabel() {
        let youtube = RateHost(urlString: "https://youtube.com/x")
        let vimeo = RateHost(urlString: "https://vimeo.com/1")
        let now = Date(timeIntervalSince1970: 1000)
        let display = HostRateDisplayState(
            state: .circuitOpen(since: now, strikes: 4),
            lastErrorKey: nil,
            concurrencyReducedToOne: true
        )
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [youtube: display, vimeo: display]),
            now: now
        )
        XCTAssertEqual(controller.chips.count, 3)
        XCTAssertEqual(controller.chips[2].label, "2 sites paused")
    }

    func testMultipleHostsMixedCoolingAndPausedShowsBoth() {
        let youtube = RateHost(urlString: "https://youtube.com/x")
        let vimeo = RateHost(urlString: "https://vimeo.com/1")
        let now = Date(timeIntervalSince1970: 1000)
        let cooling = HostRateDisplayState(
            state: .cooldown(until: now.addingTimeInterval(60), strikes: 1),
            lastErrorKey: nil,
            concurrencyReducedToOne: false
        )
        let paused = HostRateDisplayState(
            state: .circuitOpen(since: now, strikes: 4),
            lastErrorKey: nil,
            concurrencyReducedToOne: true
        )
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [youtube: cooling, vimeo: paused]),
            now: now
        )
        XCTAssertEqual(controller.chips.count, 3)
        XCTAssertEqual(controller.chips[2].label, "1 cooling down, 1 paused")
    }

    func testCircuitOpenChipLabel() {
        let yt = RateHost(urlString: "https://youtube.com/x")
        let now = Date(timeIntervalSince1970: 1000)
        let summary = [yt: HostRateDisplayState(
            state: .circuitOpen(since: now, strikes: 4),
            lastErrorKey: "rate_limited",
            concurrencyReducedToOne: true
        )]
        let controller = HealthController()
        controller.update(snapshot: snapshot(online: true, summary: summary), now: now)
        XCTAssertEqual(controller.chips[2].label, "YouTube — paused")
    }

    func testMarkBusySetsRefreshInteractionToBusy() {
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [:], shield: .down),
            now: .now
        )
        controller.markBusy(chipID: "shield")
        let chip = controller.chips.first { $0.id == "shield" }
        XCTAssertEqual(chip?.interaction, .refresh(isBusy: true))
    }

    func testClearBusyReturnsRefreshInteractionToNotBusy() {
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [:], shield: .down),
            now: .now
        )
        controller.markBusy(chipID: "shield")
        controller.clearBusy(chipID: "shield")
        let chip = controller.chips.first { $0.id == "shield" }
        XCTAssertEqual(chip?.interaction, .refresh(isBusy: false))
    }

    func testMarkBusyOnUnknownChipIDDoesNothing() {
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [:], shield: .running(port: 4416)),
            now: .now
        )
        let chipCountBefore = controller.chips.count
        controller.markBusy(chipID: "nonexistent")
        XCTAssertEqual(controller.chips.count, chipCountBefore)
    }

    func testSubsequentSnapshotUpdateClearsBusyState() {
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [:], shield: .down),
            now: .now
        )
        controller.markBusy(chipID: "shield")
        controller.update(
            snapshot: snapshot(online: true, summary: [:], shield: .running(port: 4416)),
            now: .now
        )
        let chip = controller.chips.first { $0.id == "shield" }
        XCTAssertEqual(chip?.interaction, ChipInteraction.none)
    }
}

extension HealthControllerTests {
    func testShieldRestartingShowsABusyChip() {
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [:], shield: .restarting), now: .now
        )
        XCTAssertEqual(controller.chips[0].label, "YouTube check · restarting")
        XCTAssertEqual(controller.chips[0].interaction, .refresh(isBusy: true))
    }

    func testShieldDownOffersRestartNotSetUp() {
        let controller = HealthController()
        controller.update(
            snapshot: snapshot(online: true, summary: [:], shield: .down), now: .now
        )
        XCTAssertEqual(controller.chips[0].label, "YouTube check · offline")
        XCTAssertEqual(controller.chips[0].interaction, .refresh(isBusy: false))
    }
}
