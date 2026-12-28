@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class HealthControllerTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1000)

    private func snapshot(
        online: Bool = true,
        summary: [RateHost: HostRateDisplayState] = [:],
        shield: ShieldStatus = .running(port: 4416)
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

    private func checked(_ snapshot: QueueSnapshot? = nil) -> HealthController {
        let controller = HealthController()
        controller.update(snapshot: snapshot ?? self.snapshot(), now: now)
        controller.update(
            tools: .with(ytDlp: true, ffmpeg: true, ffprobe: true),
            canReplaceItself: true,
            now: now
        )
        return controller
    }

    private func level(_ category: HealthCategory, _ controller: HealthController) -> HealthLevel? {
        controller.chips.first { $0.category == category }?.level
    }

    private func busyCategories(_ controller: HealthController) -> [HealthCategory] {
        controller.chips.filter(\.isBusy).map(\.category)
    }

    func test_fourChipsAlwaysInOrder() {
        let order: [HealthCategory] = [.connection, .signIn, .tools, .storage]
        XCTAssertEqual(HealthController().chips.map(\.category), order)
        XCTAssertEqual(checked(snapshot(online: false, shield: .down)).chips.map(\.category), order)
    }

    func test_beforeFirstChecks_chipsAreNeutral() {
        let controller = HealthController()
        XCTAssertEqual(controller.chips.map(\.level), [nil, nil, nil, nil])

        controller.update(snapshot: snapshot(online: false), now: now)
        XCTAssertEqual(controller.chips.map(\.level), [nil, nil, nil, nil], "tools are not checked yet")

        let toolsFirst = HealthController()
        toolsFirst.update(tools: .with(ytDlp: true, ffmpeg: true), canReplaceItself: true, now: now)
        XCTAssertEqual(toolsFirst.chips.map(\.level), [nil, nil, nil, nil], "no queue state yet")
    }

    func test_healthyAfterBothChecks() {
        XCTAssertEqual(checked().chips.map(\.level), [.healthy, .healthy, .healthy, .healthy])
    }

    func test_chipShowsWorstLevelOfItsCategory() {
        let cooling = HostRateDisplayState(
            state: .cooldown(until: now.addingTimeInterval(60), strikes: 1),
            lastErrorKey: nil,
            concurrencyReducedToOne: false
        )
        let host = RateHost(urlString: "https://vimeo.com/1")
        let warned = checked(snapshot(summary: [host: cooling]))
        XCTAssertEqual(level(.connection, warned), .warning)

        let offline = checked(snapshot(online: false, summary: [host: cooling]))
        XCTAssertEqual(level(.connection, offline), .blocked)
        XCTAssertEqual(level(.tools, offline), .healthy)
        XCTAssertEqual(offline.issues(in: .connection).map(\.id), [.offline, .siteCooling(host)])
    }

    func test_cannotUpdateHereReachesTheToolsChip() {
        let controller = checked()
        controller.update(tools: .with(ytDlp: true, ffmpeg: true, ffprobe: true), canReplaceItself: false, now: now)
        XCTAssertEqual(controller.issues(in: .tools).map(\.id), [.cannotUpdateHere])
        XCTAssertEqual(level(.tools, controller), .warning)
    }

    func test_settingInputsRebuildsTheChips() {
        let controller = checked()
        controller.inputs.isOnline = false
        XCTAssertEqual(level(.connection, controller), .blocked)
        controller.inputs = HealthInputs()
        XCTAssertEqual(controller.chips.map(\.level), [nil, nil, nil, nil])
    }

    func test_busyIssueMakesItsChipBusy() {
        let controller = checked(snapshot(shield: .down))
        controller.setBusy(true, for: .checkStopped)
        XCTAssertTrue(controller.isBusy(.checkStopped))
        XCTAssertEqual(busyCategories(controller), [.tools])

        controller.setBusy(false, for: .checkStopped)
        XCTAssertFalse(controller.isBusy(.checkStopped))
        XCTAssertEqual(busyCategories(controller), [])
    }

    func test_chipStaysBusyWhileItsActionRunsEvenIfTheIssueChanges() {
        let controller = checked(snapshot(shield: .down))
        controller.setBusy(true, for: .checkStopped)
        controller.update(snapshot: snapshot(shield: .restarting), now: now)
        XCTAssertEqual(busyCategories(controller), [.tools])
        controller.setBusy(false, for: .checkStopped)
        XCTAssertEqual(busyCategories(controller), [])
    }

    func test_anActionOnAnIssueThatIsNotListedMakesNoChipBusy() {
        let controller = checked()
        controller.setBusy(true, for: .checkStopped)
        XCTAssertFalse(controller.isBusy(.checkStopped))
        XCTAssertEqual(busyCategories(controller), [])
    }

    func test_unsavedListMakesStorageAProblem() {
        let controller = checked()
        let file = URL(fileURLWithPath: "/tmp/queue.json")
        controller.listCannotBeSaved(file: file, now: now)
        XCTAssertEqual(level(.storage, controller), .problem)
        XCTAssertEqual(controller.issues(in: .storage).map(\.action), [.showFile(file)])

        controller.update(snapshot: snapshot(), now: now)
        XCTAssertEqual(level(.storage, controller), .problem, "a later snapshot keeps it")
    }

    func test_chipIsSpokenAsNameAndLevel() {
        XCTAssertEqual(
            checked(snapshot(online: false, shield: .down)).chips.map(\.spokenLabel),
            ["Connection, Blocked", "Sign-in, Healthy", "Tools, Problem", "Storage, Healthy"]
        )
        XCTAssertEqual(HealthController().chips.first?.spokenLabel, "Connection, Checking")
    }
}
