@testable import GrabberKit
import TestSupport
import XCTest

final class EngineProbeFailoverTests: XCTestCase {
    private typealias Fix = EngineFixture

    private let youtube = "https://www.youtube.com/watch?v=8pDeoLrDUUM"
    private let clip = FakeMetadataProbe.success(title: "Clip")

    private func engine(_ probe: FakeMetadataProbe) -> DownloadEngine {
        Fix.engine(runner: FakeProcessRunner(), probe: probe)
    }

    private func clients(_ probe: FakeMetadataProbe) -> [String?] {
        probe.probedContexts.map(\.playerClient)
    }

    func testABotCheckMovesToTheNextClientAndSucceeds() async {
        let probe = FakeMetadataProbe()
        probe.results([.failure(.botCheck), clip])
        let result = await engine(probe).preview(youtube)
        guard case .success = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(clients(probe), ["default", "tv_simply"])
    }

    func testARefusedClientMovesToTheNextClient() async {
        let probe = FakeMetadataProbe()
        probe.results([.failure(.clientRefused), .failure(.clientRefused), clip])
        let result = await engine(probe).preview(youtube)
        guard case .success = result else { return XCTFail("expected success, got \(result)") }
        XCTAssertEqual(clients(probe), ["default", "tv_simply", "web_embedded"])
    }

    func testEveryClientFailingReturnsTheLastFailureAfterOneTryEach() async {
        let probe = FakeMetadataProbe()
        probe.result(.failure(.clientRefused))
        let result = await engine(probe).preview(youtube)
        XCTAssertEqual(result, .failure(.clientRefused))
        XCTAssertEqual(clients(probe), ["default", "tv_simply", "web_embedded"])
    }

    func testAFailureThatIsNotAboutTheClientStopsAtOnce() async {
        for failure in [MetadataError.unavailable, .private, .ageRestricted, .network, .unsupported] {
            let probe = FakeMetadataProbe()
            probe.result(.failure(failure))
            let result = await engine(probe).preview(youtube)
            XCTAssertEqual(result, .failure(failure))
            XCTAssertEqual(probe.probedURLs.count, 1, "\(failure)")
        }
    }

    func testOtherSitesAreProbedOnceWhateverTheFailure() async {
        let probe = FakeMetadataProbe()
        probe.result(.failure(.botCheck))
        let result = await engine(probe).preview("https://vimeo.com/1")
        XCTAssertEqual(result, .failure(.botCheck))
        XCTAssertEqual(probe.probedURLs.count, 1)
        XCTAssertNil(probe.probedContexts.first?.playerClient)
    }

    func testAPlaylistProbeFailsOverTheSameWay() async {
        let probe = FakeMetadataProbe()
        probe.playlistResults([.failure(.botCheck), .failure(.clientRefused)])
        probe.playlistResult(.failure(.botCheck))
        let result = await engine(probe).previewPlaylist("https://www.youtube.com/playlist?list=PL1")
        XCTAssertEqual(result, .failure(.botCheck))
        XCTAssertEqual(probe.playlistContexts.map(\.playerClient), ["default", "tv_simply", "web_embedded"])
    }

    func testAnOverlongCatalogIsCappedAtFourTries() async {
        let probe = FakeMetadataProbe()
        probe.result(.failure(.botCheck))
        let order = ScriptedPlayerClientOrder(clients: ["a", "b", "c", "d", "e", "f"])
        let engine = Fix.engine(runner: FakeProcessRunner(), probe: probe, playerClientOrder: order)
        _ = await engine.preview(youtube)
        XCTAssertEqual(probe.probedURLs.count, 4)
    }

    func testAQueuedJobProbeAlsoFailsOver() async {
        let probe = FakeMetadataProbe()
        probe.results([.failure(.botCheck), clip])
        let runner = FakeProcessRunner()
        runner.script(Fix.completingScript(), forPathEndingIn: "yt-dlp")
        let engine = Fix.engine(runner: runner, probe: probe)
        let collector = EventCollector(engine.events)
        let id = await submitJob(engine, Fix.request(url: youtube))
        await expectState(collector, id) { $0 == .completed }
        XCTAssertEqual(clients(probe), ["default", "tv_simply"])
        await engine.shutdown()
    }
}
