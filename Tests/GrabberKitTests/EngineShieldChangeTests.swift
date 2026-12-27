@testable import GrabberKit
import TestSupport
import XCTest

final class EngineShieldChangeTests: XCTestCase {
    func test_aChangeTheEngineDidNotAskFor_reachesTheSnapshot() async throws {
        let provider = FakePotProvider()
        let engine = EngineFixture.engine(
            runner: FakeProcessRunner(), probe: FakeMetadataProbe(), potProvider: provider
        )
        let collector = EventCollector(engine.events)

        provider.push(.restarting)

        try await waitUntil(timeout: .seconds(2)) {
            collector.latestSnapshot()?.shieldStatus == .restarting
        }
    }
}
