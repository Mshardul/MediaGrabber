@testable import GrabberKit
import TestSupport
import XCTest

final class EngineJsRuntimeTests: XCTestCase {
    private typealias Fix = EngineFixture

    private let node = URL(fileURLWithPath: "/Applications/MediaGrabber.app/Contents/Resources/Tools/node")

    func testYouTubeGetsTheBundledRuntime() async {
        let engine = Fix.engine(runner: FakeProcessRunner(), probe: FakeMetadataProbe(), nodeURL: node)
        let context = await engine.makeContext(url: "https://www.youtube.com/watch?v=x", attempt: 0)
        XCTAssertEqual(context.jsRuntimeURL, node)
    }

    func testOtherSitesDoNotGetARuntime() async {
        let engine = Fix.engine(runner: FakeProcessRunner(), probe: FakeMetadataProbe(), nodeURL: node)
        let context = await engine.makeContext(url: "https://vimeo.com/1", attempt: 0)
        XCTAssertNil(context.jsRuntimeURL)
    }

    func testWithoutABundledRuntimeNothingIsPassed() async {
        let engine = Fix.engine(runner: FakeProcessRunner(), probe: FakeMetadataProbe())
        let context = await engine.makeContext(url: "https://www.youtube.com/watch?v=x", attempt: 0)
        XCTAssertNil(context.jsRuntimeURL)
    }
}
