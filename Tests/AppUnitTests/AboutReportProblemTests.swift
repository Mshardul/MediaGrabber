import AppKit
@testable import MediaGrabber
import SwiftUI
import TestSupport
import XCTest

@MainActor
final class AboutReportProblemTests: XCTestCase {
    func test_reportAProblem_opensDiagnostics() {
        let model = AppModelTestHelpers.makeModel(
            defaults: TestLocations.settings(),
            logDirectory: TestLocations.make().logs
        )
        model.page = .about(.about)
        let hosting = NSHostingView(
            rootView: AboutView(selectedTab: .about).environment(model)
        )

        XCTAssertGreaterThan(hosting.fittingSize.height, 0)
        model.showDiagnostics()
        XCTAssertEqual(model.page, .preferences(.diagnostics))
    }
}
