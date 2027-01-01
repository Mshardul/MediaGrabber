@testable import GrabberKit
import TestSupport
import XCTest

final class EngineDiagnosticsTests: XCTestCase {
    func test_idleEngine_reportsNoPortAndNoDetectedClient() async {
        let engine = EngineFixture.engine(runner: FakeProcessRunner(), probe: FakeMetadataProbe())
        let facts = await engine.diagnostics()
        XCTAssertNil(facts.helperPort)
        XCTAssertEqual(facts.clientOrder, PlayerClientRotation.bundled)
        XCTAssertNil(facts.lastClient)
        await engine.shutdown()
    }

    func test_afterYouTubePreview_reportsTheClientItUsed() async {
        let probe = FakeMetadataProbe(default: FakeMetadataProbe.success(title: "Clip"))
        let engine = EngineFixture.engine(runner: FakeProcessRunner(), probe: probe)
        _ = await engine.preview("https://www.youtube.com/watch?v=dQw4w9WgXcQ", onWait: nil)
        let facts = await engine.diagnostics()
        XCTAssertEqual(facts.lastClient, "default")
        await engine.shutdown()
    }
}
