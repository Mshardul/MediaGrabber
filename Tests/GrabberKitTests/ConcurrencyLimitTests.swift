@testable import GrabberKit
import TestSupport
import XCTest

final class ConcurrencyLimitTests: XCTestCase {
    private typealias Fix = EngineFixture

    private func preferences(limit: Int) throws -> Preferences {
        let preferences = try Preferences(
            defaults: XCTUnwrap(UserDefaults(suiteName: UUID().uuidString)),
            downloadsFolder: TestLocations.make().downloads
        )
        preferences.maxConcurrentDownloads = limit
        return preferences
    }

    // No cap override, so the limit comes from the preference as it does in the app.
    private func engine(_ preferences: Preferences) -> DownloadEngine {
        let runner = FakeProcessRunner()
        runner.perRunDelay = .seconds(30)
        let probe = FakeMetadataProbe()
        probe.result(FakeMetadataProbe.success(title: "Clip"))
        return DownloadEngine(
            dependencies: EngineDependencies(
                runner: runner,
                probe: probe,
                envProbe: FakeEnvironmentProbe(.with(ytDlp: true, ffmpeg: true)),
                clock: SystemClock(),
                ytDlp: .fixed(Fix.ytDlp),
                jobLogDir: Fix.scratchLogDir(),
                cookieBrowsers: TestLocations.make().browsers,
                locations: TestLocations.make(),
                ffprobeURL: Fix.ffprobe,
                ffprobeIsExecutable: { _ in true },
                networkMonitor: FakeNetworkMonitor()
            ),
            preferences: preferences
        )
    }

    func test_raisedLimit_startsAWaitingJob() async throws {
        let preferences = try preferences(limit: 1)
        let engine = engine(preferences)
        let collector = EventCollector(engine.events)
        let first = await submitJob(engine, Fix.request(url: "https://archive.org/details/a"))
        let second = await submitJob(engine, Fix.request(url: "https://archive.org/details/b"))
        await expectState(collector, first) { $0 == .running }

        preferences.maxConcurrentDownloads = 2
        await engine.applyConcurrencyLimit()

        await expectState(collector, second) { $0 == .running }
        await engine.shutdown()
    }

    func test_loweredLimit_stopsNothing() async throws {
        let preferences = try preferences(limit: 2)
        let engine = engine(preferences)
        let collector = EventCollector(engine.events)
        let first = await submitJob(engine, Fix.request(url: "https://archive.org/details/a"))
        let second = await submitJob(engine, Fix.request(url: "https://archive.org/details/b"))
        await expectState(collector, first) { $0 == .running }
        await expectState(collector, second) { $0 == .running }

        preferences.maxConcurrentDownloads = 1
        await engine.applyConcurrencyLimit()

        let running = await engine.currentSnapshot().jobs.filter { $0.state == .running }.count
        XCTAssertEqual(running, 2)
        await engine.shutdown()
    }
}
