@testable import GrabberKit
@testable import MediaGrabber
import TestSupport
import XCTest

@MainActor
final class HealthActionsTests: XCTestCase {
    private var suiteName = ""
    private var defaults = UserDefaults.standard
    private var logDirectory: URL!
    private let engine = FakeEngine()
    private let revealSink = FakeRevealSink()
    private let openURLSink = FakeOpenURLSink()
    private let pasteboard = FakePasteboard()

    override func setUp() async throws {
        suiteName = "mg.healthactions.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        logDirectory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("mg-healthactions-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        defaults.removePersistentDomain(forName: suiteName)
        try? FileManager.default.removeItem(at: logDirectory)
    }

    private func makeModel(envReady: Bool = true) -> AppModel {
        AppModelTestHelpers.makeModel(
            defaults: defaults,
            logDirectory: logDirectory,
            engine: engine,
            envReady: envReady,
            revealSink: revealSink,
            openURLSink: openURLSink,
            pasteboard: pasteboard
        )
    }

    private func report(
        _ model: AppModel,
        online: Bool = true,
        paused: [String] = [],
        shield: ShieldStatus = .running(port: 4416)
    ) {
        let rates = paused.map { url in
            (RateHost(urlString: url), HostRateDisplayState(
                state: .circuitOpen(since: .now, strikes: 3),
                lastErrorKey: nil,
                concurrencyReducedToOne: false
            ))
        }
        model.healthController.update(
            snapshot: QueueSnapshot(
                jobs: [],
                revision: 1,
                queueHalt: nil,
                hostRateSummary: Dictionary(uniqueKeysWithValues: rates),
                isOnline: online,
                shieldStatus: shield
            ),
            now: .now
        )
        model.healthController.update(
            tools: .with(ytDlp: true, ffmpeg: true, ffprobe: true),
            canReplaceItself: true,
            now: .now
        )
    }

    private func alerts(_ model: AppModel) -> [String] {
        model.alertCenter.items.map(\.text)
    }

    private func ids(_ model: AppModel, _ category: HealthCategory) -> [HealthIssue.ID] {
        model.healthController.issues(in: category).map(\.id)
    }

    func test_restartCheck_success_raisesNoAlert() async {
        let model = makeModel()
        report(model, shield: .down)

        await model.run(.restartCheck, for: .checkStopped)

        XCTAssertEqual(engine.restartShieldCalls, 1)
        XCTAssertEqual(alerts(model), [])
        XCTAssertFalse(model.healthController.isBusy(.checkStopped))
    }

    func test_restartCheck_failure_alerts() async {
        engine.setRestartShieldResult(false)
        let model = makeModel()
        report(model, shield: .down)

        await model.run(.restartCheck, for: .checkStopped)

        XCTAssertEqual(alerts(model), ["Couldn't restart the YouTube check."])
    }

    func test_checkConnection_backOnline_raisesNoAlert() async {
        let model = makeModel()
        report(model, online: false)

        await model.run(.checkConnection, for: .offline)

        XCTAssertEqual(engine.recheckCalls, 1)
        XCTAssertEqual(alerts(model), [])
    }

    func test_checkConnection_stillOffline_alerts() async {
        engine.setRecheckResult(false)
        let model = makeModel()
        report(model, online: false)

        await model.run(.checkConnection, for: .offline)

        XCTAssertEqual(alerts(model), ["Still offline."])
        XCTAssertEqual(model.alertCenter.items.map(\.level), [.problem])
    }

    func test_retrySite_resetsOnlyThatSiteAndLeavesTheOthersListed() async {
        let model = makeModel()
        report(model, paused: ["https://vimeo.com/1", "https://youtube.com/watch?v=1"])
        let vimeo = RateHost(urlString: "https://vimeo.com/1")
        let youTube = RateHost(urlString: "https://youtube.com/watch?v=1")
        XCTAssertEqual(Set(ids(model, .connection)), [.sitePaused(vimeo), .sitePaused(youTube)])

        await model.run(.retrySite(vimeo), for: .sitePaused(vimeo))

        XCTAssertEqual(engine.resetHosts, [vimeo])
        XCTAssertEqual(alerts(model), [])

        report(model, paused: ["https://youtube.com/watch?v=1"])
        XCTAssertEqual(ids(model, .connection), [.sitePaused(youTube)])
    }

    func test_downloadAgain_opensTheLatestReleasePage() async {
        let model = makeModel()

        await model.run(.downloadAgain, for: .damagedCopy)

        XCTAssertEqual(
            openURLSink.opened.map(\.absoluteString),
            ["https://github.com/Mshardul/MediaGrabber/releases/latest"]
        )
        XCTAssertEqual(alerts(model), [])
    }

    func test_downloadAgain_failureToOpenAlerts() async {
        openURLSink.succeeds = false
        let model = makeModel()

        await model.run(.downloadAgain, for: .damagedCopy)

        XCTAssertEqual(alerts(model), ["Couldn't open the download page."])
    }

    func test_downloadAgain_failureOffersTheLink() async throws {
        openURLSink.succeeds = false
        let model = makeModel()

        await model.run(.downloadAgain, for: .damagedCopy)
        let alert = try XCTUnwrap(model.alertCenter.items.first)
        await alert.action?()

        XCTAssertEqual(alert.actionTitle, "Copy link")
        XCTAssertTrue(alert.staysUntilClosed)
        XCTAssertEqual(pasteboard.readString(), "https://github.com/Mshardul/MediaGrabber/releases/latest")
    }

    func test_downloadAgain_failureIsLogged() async throws {
        openURLSink.succeeds = false
        let model = makeModel()

        await model.run(.downloadAgain, for: .damagedCopy)

        XCTAssertTrue(try AppModelTestHelpers.logContainsEvent("download_page.open_failed", in: logDirectory))
    }

    func test_showFile_missingIsLogged() async throws {
        let model = makeModel()

        await model.run(.showFile(logDirectory.appendingPathComponent("gone.json")), for: .listNotSaved)

        XCTAssertTrue(try AppModelTestHelpers.logContainsEvent("reveal.file_missing", in: logDirectory))
    }

    func test_showFile_revealsIt() async {
        let model = makeModel()
        let file = logDirectory.appendingPathComponent("queue.json")
        FileManager.default.createFile(atPath: file.path, contents: Data())

        await model.run(.showFile(file), for: .listNotSaved)

        XCTAssertEqual(revealSink.revealed, [file])
        XCTAssertEqual(alerts(model), [])
    }

    func test_showFile_missingFileAlerts() async {
        let model = makeModel()

        await model.run(.showFile(logDirectory.appendingPathComponent("gone.json")), for: .listNotSaved)

        XCTAssertEqual(revealSink.revealed, [])
        XCTAssertEqual(alerts(model), ["The file is no longer at that location."])
    }

    func test_secondPressWhileRunningDoesNothing() async throws {
        let (release, finish) = AsyncStream<Void>.makeStream()
        let presses = LockedBox(0)
        // Only the first press is held, so a second one that gets through fails the count instead of hanging.
        engine.setRestartShieldGate {
            let isFirst = presses.mutate { count -> Bool in
                count += 1
                return count == 1
            }
            guard isFirst else { return }
            for await _ in release {}
        }
        let model = makeModel()
        report(model, shield: .down)

        let first = Task { await model.run(.restartCheck, for: .checkStopped) }
        try await pollUntil { engine.restartShieldCalls > 0 }
        XCTAssertTrue(model.healthController.isBusy(.checkStopped))
        await model.run(.restartCheck, for: .checkStopped)
        XCTAssertEqual(engine.restartShieldCalls, 1)

        finish.finish()
        await first.value
        XCTAssertFalse(model.healthController.isBusy(.checkStopped))
    }

    func test_failedActionKeepsTheIssueListed() async {
        engine.setRestartShieldResult(false)
        let model = makeModel()
        report(model, shield: .down)

        await model.run(.restartCheck, for: .checkStopped)

        XCTAssertEqual(ids(model, .tools), [.checkStopped])
        XCTAssertFalse(model.healthController.isBusy(.checkStopped))
    }

    func test_clearedIssueLeavesTheOpenDialog() {
        let model = makeModel()
        report(model, online: false)
        model.openHealthCategory = .connection
        XCTAssertEqual(ids(model, .connection), [.offline])

        report(model)

        XCTAssertEqual(ids(model, .connection), [])
        XCTAssertEqual(model.openHealthCategory, .connection)
    }

    func test_openIssuesDialogLocksTheWindowButIsNotAQuestion() {
        let model = makeModel()
        model.openHealthCategory = .tools

        XCTAssertTrue(model.isDialogPresented)
        XCTAssertFalse(model.isQuestionPresented)
    }

    func test_onboardingClosesTheIssuesDialog() async {
        let model = makeModel(envReady: false)
        model.openHealthCategory = .tools

        await model.refreshOnboardingState()

        XCTAssertNil(model.openHealthCategory)
    }

    func test_fixButtonLooksFollowTheLevel() {
        XCTAssertEqual(HealthLevel.blocked.fixLook, .main)
        XCTAssertEqual(HealthLevel.problem.fixLook, .main)
        XCTAssertEqual(HealthLevel.warning.fixLook, .standard)
    }

    func test_actionTitles() {
        let host = RateHost(urlString: "https://vimeo.com/1")
        let actions: [HealthIssue.Action] = [
            .checkConnection, .retrySite(host), .restartCheck, .downloadAgain, .moveToApplications,
            .showFile(logDirectory)
        ]
        XCTAssertEqual(actions.map(\.title), [
            "Check again", "Retry now", "Restart", "Download again", "Move to Applications", "Show file"
        ])
    }

    func test_cooldownSentenceEndsWithTheRemainingTime() {
        let now = Date(timeIntervalSince1970: 1000)
        let model = makeModel()
        model.healthController.inputs.hostRates = [
            RateHost(urlString: "https://vimeo.com/1"): HostRateDisplayState(
                state: .cooldown(until: now.addingTimeInterval(269), strikes: 1),
                lastErrorKey: nil,
                concurrencyReducedToOne: false
            )
        ]

        let issue = model.healthController.issues(in: .connection).first

        XCTAssertEqual(issue?.shownSentence(now: now), "Downloads from Vimeo resume in 4:29.")
    }
}
