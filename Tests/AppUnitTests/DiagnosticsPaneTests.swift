import Foundation
@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
private final class SpySharePresenter: SharePresenting {
    var sharedData: Data?
    var sharedFilename: String?
    var fails = false

    func share(data: Data, filename: String, onFailure: @MainActor (any Error) -> Void) {
        sharedData = data
        sharedFilename = filename
        if fails {
            onFailure(CocoaError(.fileWriteUnknown))
        }
    }
}

private struct EmptyLogReader: LogReading {
    func appLogTail() -> String {
        ""
    }

    func mostRecentJobLog() -> String? {
        nil
    }
}

@MainActor
final class DiagnosticsPaneTests: XCTestCase {
    private let pasteboard = FakePasteboard()
    private let spy = SpySharePresenter()
    private let suite = "DiagnosticsPaneTests-\(UUID().uuidString)"

    private func makeApp(probe: Result<MediaMetadata, MetadataError>) throws -> AppModel {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let locations = TestLocations.make()
        let fake = FakeMetadataProbe(default: probe)
        return AppModel(
            engine: FakeEngine(),
            prefs: Preferences(defaults: defaults, downloadsFolder: locations.downloads),
            log: LogWriter(directory: locations.logs),
            locations: locations,
            defaults: defaults,
            suppression: UserDefaultsSuppressionStore(defaults: defaults),
            envProbe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true, ffprobe: true)),
            appUpdating: IdleAppUpdating(),
            makeCanaryProbe: { _ in fake },
            sharePresenter: spy,
            pasteboard: pasteboard
        )
    }

    private func passing() -> Result<MediaMetadata, MetadataError> {
        FakeMetadataProbe.success(title: "Big Buck Bunny")
    }

    private func makeModel(_ app: AppModel) -> DiagnosticsPaneModel {
        DiagnosticsPaneModel(appModel: app, logReader: EmptyLogReader())
    }

    private func value(_ label: String, in model: DiagnosticsPaneModel) -> String? {
        (model.facts.health + model.facts.technical).first { $0.label == label }?.value
    }

    func test_beforeCheck_saysNotCheckedYet() async throws {
        let model = try makeModel(makeApp(probe: passing()))
        await model.load()
        XCTAssertEqual(value("Last check", in: model), "Not checked yet")
        XCTAssertEqual(value("Downloader", in: model), "Not checked yet")
    }

    func test_afterCheck_reportUsesPlainWordingAndHoldsEveryRow() async throws {
        let model = try makeModel(makeApp(probe: passing()))
        await model.runCheck()
        XCTAssertEqual(value("Last check", in: model), "Passed, just now")
        XCTAssertEqual(value("Downloader", in: model), "Working")
        XCTAssertEqual(value("Helper port", in: model), "127.0.0.1:8421")
        for row in model.facts.health + model.facts.technical {
            XCTAssertTrue(model.facts.reportText.contains("\(row.label): \(row.value)"))
        }
        XCTAssertFalse(model.facts.reportText.contains("yt-dlp"))
        XCTAssertFalse(model.facts.reportText.contains("ffmpeg"))
        XCTAssertFalse(model.facts.reportText.contains("Canary"))
    }

    func test_failedCheck_isKeptForTheNextVisit() async throws {
        let app = try makeApp(probe: .failure(.network))
        await makeModel(app).runCheck()
        let next = makeModel(app)
        await next.load()
        XCTAssertEqual(next.lastCheck?.passed, false)
    }

    func test_offline_isReported() throws {
        let app = try makeApp(probe: passing())
        app.healthController.update(snapshot: QueueSnapshot(
            jobs: [],
            revision: 1,
            queueHalt: nil,
            hostRateSummary: [:],
            isOnline: false
        ), now: .now)
        XCTAssertEqual(value("Connection", in: makeModel(app)), "Offline")
    }

    func test_damagedLastCheck_readsAsNotChecked() async throws {
        let app = try makeApp(probe: passing())
        app.defaults.set(Data("junk".utf8), forKey: LastCheckStore.key)
        let model = makeModel(app)
        await model.load()
        XCTAssertEqual(value("Last check", in: model), "Not checked yet")
    }

    func test_resetSettings_keepsTheLastCheck() async throws {
        let app = try makeApp(probe: passing())
        await makeModel(app).runCheck()
        await app.resetAllSettings()
        let next = makeModel(app)
        await next.load()
        XCTAssertEqual(next.lastCheck?.passed, true)
    }

    func test_missingFileChecker_marksMediaToolsMissing() throws {
        let app = try makeApp(probe: passing())
        app.applyToolReport(.with(ytDlp: true, ffmpeg: true))
        XCTAssertEqual(value("Media tools", in: makeModel(app)), "Not found")
    }

    func test_pausedSite_takesTheLevelOfItsChip() throws {
        let app = try makeApp(probe: passing())
        app.healthController.inputs.hostRates = [
            RateHost(urlString: "https://www.youtube.com/watch"): HostRateDisplayState(
                state: .circuitOpen(since: .now, strikes: 3),
                lastErrorKey: nil,
                concurrencyReducedToOne: false
            )
        ]
        let row = makeModel(app).facts.health.first { $0.label == "Slowdowns" }
        XCTAssertEqual(row?.level, .blocked)
    }

    func test_copyReport_writesTheRowsAndSaysSo() async throws {
        let app = try makeApp(probe: passing())
        let model = makeModel(app)
        await model.runCheck()
        await model.copyReport()
        XCTAssertEqual(pasteboard.readString(), model.facts.reportText)
        XCTAssertTrue(app.alertCenter.items.contains { $0.text == "Report copied." })
    }

    func test_share_listsFilesThenSharesAfterConfirming() async throws {
        let app = try makeApp(probe: passing())
        let model = makeModel(app)
        let share = Task { await model.shareDiagnosticBundle() }
        try await pollUntil { app.pendingConfirmation != nil }
        let request = try XCTUnwrap(app.pendingConfirmation)
        XCTAssertEqual(request.items.count, 1, "empty logs are not listed")
        XCTAssertTrue(request.items[0].hasPrefix("report.txt, "))
        XCTAssertNil(spy.sharedData)
        app.resolveConfirmation(true, suppressFutures: false)
        await share.value
        XCTAssertEqual(spy.sharedFilename, "MediaGrabber-Diagnostics.zip")
        XCTAssertNotNil(spy.sharedData)
    }

    func test_share_cancelledSharesNothing() async throws {
        let app = try makeApp(probe: passing())
        let share = Task { await self.makeModel(app).shareDiagnosticBundle() }
        try await pollUntil { app.pendingConfirmation != nil }
        app.resolveConfirmation(false, suppressFutures: false)
        await share.value
        XCTAssertNil(spy.sharedData)
    }

    func test_failedCheck_writesARedactedProbeLine() async throws {
        let locations = TestLocations.make()
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        let missing = ToolInfo(
            path: locations.applicationSupport.appendingPathComponent("missing-yt-dlp"),
            version: "0"
        )
        let app = AppModel(
            engine: FakeEngine(),
            prefs: Preferences(defaults: defaults, downloadsFolder: locations.downloads),
            log: LogWriter(directory: locations.logs),
            locations: locations,
            defaults: defaults,
            suppression: UserDefaultsSuppressionStore(defaults: defaults),
            envProbe: FakeEnvironmentProbe(EnvironmentReport(ytDlp: missing, ffmpeg: missing, ffprobe: missing)),
            appUpdating: IdleAppUpdating()
        )
        await makeModel(app).runCheck()
        XCTAssertTrue(try AppModelTestHelpers.logContainsEvent("probe.process", in: locations.logs))
        let log = try String(contentsOf: locations.logs.appendingPathComponent("app.log"), encoding: .utf8)
        XCTAssertFalse(log.contains(locations.home.path), log)
    }
}
