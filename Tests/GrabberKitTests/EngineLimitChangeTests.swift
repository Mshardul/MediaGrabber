@testable import GrabberKit
import TestSupport
import XCTest

final class EngineLimitChangeTests: XCTestCase {
    private typealias Fix = EngineFixture

    private let host = RateHost(urlString: "https://youtube.com")

    // No cap override, so the limit comes from the preference as it does in the app.
    private func engine(_ preferences: Preferences, network: FakeNetworkMonitor) -> DownloadEngine {
        let runner = FakeProcessRunner()
        runner.script(.stderr("ERROR: HTTP Error 429: Too Many Requests", exitCode: 1), forPathEndingIn: "yt-dlp")
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        return DownloadEngine(
            dependencies: EngineDependencies(
                runner: runner,
                probe: probe,
                envProbe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
                clock: FakeClock(now: Date(timeIntervalSince1970: 1000)),
                ytDlp: .fixed(Fix.ytDlp),
                jobLogDir: Fix.scratchLogDir(),
                cookieBrowsers: TestLocations.make().browsers,
                locations: TestLocations.make(),
                ffprobeURL: Fix.ffprobe,
                ffprobeIsExecutable: { _ in true },
                networkMonitor: network
            ),
            preferences: preferences
        )
    }

    private func isReduced(_ engine: DownloadEngine) async -> Bool {
        await engine.currentSnapshot().hostRateSummary[host]?.concurrencyReducedToOne ?? false
    }

    private func strikeOnce(_ engine: DownloadEngine, _ collector: EventCollector) async -> UUID {
        let id = await submitJob(engine, Fix.request(url: "https://youtube.com/watch?v=a"))
        let cooled = await collector.waitForState(id) {
            if case .cooldown = $0 {
                return true
            }
            return false
        }
        XCTAssertTrue(cooled)
        return id
    }

    private func preferences() throws -> Preferences {
        let preferences = try Preferences(
            defaults: XCTUnwrap(UserDefaults(suiteName: UUID().uuidString)),
            downloadsFolder: TestLocations.make().downloads
        )
        preferences.maxConcurrentDownloads = 3
        return preferences
    }

    func test_aLimitSetToOneDropsTheOneAtATimeClaimAtOnce() async throws {
        let preferences = try preferences()
        let engine = engine(preferences, network: FakeNetworkMonitor())
        let collector = EventCollector(engine.events)
        _ = await strikeOnce(engine, collector)
        let before = await isReduced(engine)
        XCTAssertTrue(before)

        preferences.maxConcurrentDownloads = 1

        let after = await isReduced(engine)
        XCTAssertFalse(after)
    }

    func test_aLimitSetToOneWhileTheQueueIsHaltedDropsTheClaim() async throws {
        let preferences = try preferences()
        let network = FakeNetworkMonitor()
        let engine = engine(preferences, network: network)
        let collector = EventCollector(engine.events)
        let id = await strikeOnce(engine, collector)

        network.goOffline()
        let halted = await collector.waitForState(id) { _ in collector.latestSnapshot()?.queueHalt == .networkDown }
        XCTAssertTrue(halted)
        preferences.maxConcurrentDownloads = 1

        let after = await isReduced(engine)
        XCTAssertFalse(after)
    }
}
