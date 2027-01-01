@testable import GrabberKit
@testable import MediaGrabber
import XCTest

final class DiagnosticsFactsTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    func test_healthLabels_followTheDesignedOrder() {
        XCTAssertEqual(
            facts().health.map(\.label),
            [
                "MediaGrabber", "Last check", "Downloader", "Media tools",
                "YouTube check", "Browser sign-in", "Connection", "Slowdowns"
            ]
        )
    }

    func test_beforeAnyCheck_readsNotCheckedYet() {
        XCTAssertEqual(value("Last check"), DiagnosticsFacts.notChecked)
        XCTAssertEqual(value("Downloader"), DiagnosticsFacts.notChecked)
        XCTAssertEqual(value("Media tools"), DiagnosticsFacts.notChecked)
        XCTAssertEqual(value("YouTube check"), DiagnosticsFacts.notChecked)
    }

    func test_passedCheck_readsPassedJustNow() {
        let check = LastCheck(passed: true, date: now.addingTimeInterval(-10))
        XCTAssertEqual(value("Last check", lastCheck: check), "Passed, just now")
    }

    func test_toolsAndHelperAndConnection_usePlainStates() {
        var inputs = HealthInputs()
        inputs.tools = .with(ytDlp: true, ffmpeg: true, ffprobe: true)
        inputs.shield = .running(port: 4416)
        inputs.isOnline = false
        let built = facts(health: inputs)
        XCTAssertEqual(built.health.first { $0.label == "Downloader" }?.value, "Working")
        XCTAssertEqual(built.health.first { $0.label == "Media tools" }?.value, "Working")
        XCTAssertEqual(built.health.first { $0.label == "YouTube check" }?.value, "Running")
        XCTAssertEqual(built.health.first { $0.label == "Connection" }?.value, "Offline")
        XCTAssertEqual(built.health.first { $0.label == "Slowdowns" }?.value, "None")
    }

    func test_technicalRows_andReport_holdEveryFact() {
        let engine = EngineDiagnostics(helperPort: 4416, clientOrder: ["default", "tv_simply"], lastClient: "default")
        let built = facts(engine: engine)
        XCTAssertEqual(built.technical.map(\.label), ["Helper port", "Client order", "Detected client"])
        XCTAssertEqual(built.technical.map(\.value), ["127.0.0.1:4416", "default, tv_simply", "default"])
        for row in built.health + built.technical {
            XCTAssertTrue(built.reportText.contains("\(row.label): \(row.value)"), row.label)
        }
    }

    func test_missingHelperPortAndClient_readNone() {
        let built = facts(engine: EngineDiagnostics())
        XCTAssertEqual(built.technical.first { $0.label == "Helper port" }?.value, "None")
        XCTAssertEqual(built.technical.first { $0.label == "Detected client" }?.value, "None yet")
    }

    private func facts(
        lastCheck: LastCheck? = nil,
        health: HealthInputs = HealthInputs(),
        engine: EngineDiagnostics = EngineDiagnostics()
    ) -> DiagnosticsFacts {
        DiagnosticsFacts.make(DiagnosticsFacts.Sources(
            appVersion: "1.0.0",
            lastCheck: lastCheck,
            health: health,
            signIn: DiagnosticRow(label: "Browser sign-in", value: "Not used"),
            engine: engine,
            now: now
        ))
    }

    private func value(_ label: String, lastCheck: LastCheck? = nil) -> String? {
        facts(lastCheck: lastCheck).health.first { $0.label == label }?.value
    }
}
