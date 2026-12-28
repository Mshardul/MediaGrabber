@testable import MediaGrabber
import SwiftUI
import XCTest

@MainActor
final class PreferencesLayoutTests: XCTestCase {
    private func height(of view: some View) -> CGFloat {
        NSHostingView(rootView: view).fittingSize.height
    }

    private var segment: some View {
        SkinnedSegment("Sample", options: [1, 2], selection: .constant(1)) { "\($0)" }
    }

    private var stepper: some View {
        SkinnedStepper(value: .constant(3), in: 1 ... 6)
    }

    private var picker: some View {
        SkinnedPicker(caption: "c", rows: [SkinnedPickerRow(id: 1, title: "One")], selection: .constant(1))
    }

    func test_rowControls_shareOneHeight() {
        XCTAssertEqual(height(of: segment), 34, "segment")
        XCTAssertEqual(height(of: stepper), 34, "stepper")
        XCTAssertEqual(height(of: picker), 34, "picker")
    }

    func test_rows_shareOneHeightWhateverTheControl() {
        XCTAssertEqual(height(of: PrefRow("A", icon: .folder) { self.segment }), 52, "segment row")
        XCTAssertEqual(height(of: PrefRow("B", icon: .folder) { self.stepper }), 52, "stepper row")
        XCTAssertEqual(height(of: PrefRow("C", icon: .folder) { self.picker }), 52, "picker row")
        XCTAssertEqual(height(of: PrefRow("D", icon: .folder) { Text("fact") }), 52, "fact row")
    }

    func test_rowTile_is30Points() {
        XCTAssertEqual(PrefLayout.tileSize, 30)
    }
}
