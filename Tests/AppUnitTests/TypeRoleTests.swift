import AppKit
@testable import MediaGrabber
import SwiftUI
import XCTest

final class TypeRoleTests: XCTestCase {
    func test_rolesResolveFamilySizeAndTracking() {
        let aurora = Theme(.aurora).style(.hero)
        XCTAssertEqual(aurora.family, "Sora")
        XCTAssertEqual(aurora.size, 32)
        XCTAssertEqual(aurora.weight, .semibold)
        XCTAssertEqual(aurora.tracking, -0.96, accuracy: 0.001)

        let tapeDeck = Theme(.tapeDeck).style(.hero)
        XCTAssertEqual(tapeDeck.family, "Bricolage Grotesque")
        XCTAssertEqual(tapeDeck.weight, .heavy)
    }

    func test_tableHeaderIsUppercaseAndTracked() {
        let theme = Theme(.tapeDeck)
        let header = theme.style(.tableHeader)
        XCTAssertTrue(header.uppercase)
        XCTAssertEqual(header.tracking, 0.8, accuracy: 0.001)
        XCTAssertEqual(header.family, theme.monoFamily)
    }

    @MainActor
    func test_everyRoleResolvesABundledFace() {
        for theme in [Theme(.aurora), Theme(.tapeDeck)] {
            for role in TypeRole.allCases {
                XCTAssertEqual(theme.nsFont(role).familyName, theme.style(role).family, "\(theme.kind) \(role)")
            }
        }
    }

    @MainActor
    func test_gridTokensFollowAThemeChange() {
        XCTAssertEqual(DownloadsGridTokens.make(theme: Theme(.aurora)).header.familyName, "JetBrains Mono")
        XCTAssertEqual(DownloadsGridTokens.make(theme: Theme(.tapeDeck)).header.familyName, "DM Mono")
    }
}
