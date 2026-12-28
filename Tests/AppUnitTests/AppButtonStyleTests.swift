import AppKit
import GrabberKit
@testable import MediaGrabber
import SwiftUI
import XCTest

final class AppButtonStyleTests: XCTestCase {
    func test_heights() {
        XCTAssertEqual(ButtonHeight.large.points, 44)
        XCTAssertEqual(ButtonHeight.standard.points, 34)
        XCTAssertEqual(ButtonHeight.compact.points, 28)
    }

    func test_widths() {
        XCTAssertEqual(ButtonWidth.wide.points(height: .standard), 184)
        XCTAssertEqual(ButtonWidth.compact.points(height: .standard), 144)
        XCTAssertNil(ButtonWidth.hug.points(height: .standard))
        XCTAssertNil(ButtonWidth.fill.points(height: .standard))
        XCTAssertEqual(ButtonWidth.square.points(height: .compact), 28)
    }

    @MainActor
    func test_buttonInPreferencesRowFillsControlColumn() {
        var measured: CGFloat = 0
        let row = PrefRow("Sites", icon: .folder) {
            Button("Remove") {}
                .appButton(.standard)
                .background(GeometryReader { proxy -> Color in
                    measured = proxy.size.width
                    return .clear
                })
        }
        _ = ImageRenderer(content: row.frame(width: 700)).nsImage
        XCTAssertEqual(measured, PrefLayout.controlWidth)
    }

    @MainActor
    func test_longestCompactLabelFits() {
        let dialog = [
            "Restart", "Cancel", "Download Again", "OK", "Grab", "Not now", "Start now", "Remove", "Cancel All",
            "Keep", "Move Rows", "Move", "Reset", "Use sign-in", "Quit Anyway", UninstallCopy.confirmButton
        ]
        let other = ["Continue", "Dismiss", "Set it up", "Retry all", "Retry now", "Select all", "Select none"]
        let regular = dialog + other
        let large = ["Grab", "Set up now", "Setting up…", "Try again", "Done"]
        for theme in [Theme(.aurora), Theme(.tapeDeck)] {
            for (titles, role) in [(regular, TypeRole.button), (large, TypeRole.largeButton)] {
                for title in titles {
                    let width = (title as NSString).size(withAttributes: [.font: theme.nsFont(role)]).width
                    XCTAssertLessThanOrEqual(width + 2 * Spacing.s2, ControlSize.compactWidth, "\(theme.kind) \(title)")
                }
            }
        }
    }
}
