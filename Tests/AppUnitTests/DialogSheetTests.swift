import AppKit
@testable import GrabberKit
@testable import MediaGrabber
import SwiftUI
import TestSupport
import XCTest

@MainActor
final class DialogSheetTests: XCTestCase {
    private struct Harness: View {
        let model: AppModel

        var body: some View {
            HomeView()
                .confirmationOverlay(model)
                .environment(model)
        }
    }

    private struct PopoverHarness: View {
        @Bindable var probe: DialogContainmentTests.Probe

        var body: some View {
            Color.clear
                .closesWhenDisabled($probe.isPresented)
                .disabled(probe.dialogHasField)
        }
    }

    private var window: NSWindow!

    override func setUp() async throws {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 700),
            styleMask: [.titled], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
    }

    override func tearDown() async throws {
        if let sheet = window.attachedSheet {
            window.endSheet(sheet)
        }
        window.close()
        window = nil
    }

    private func views(in view: NSView) -> [NSView] {
        [view] + view.subviews.flatMap(views)
    }

    private var sheetField: NSTextField? {
        window.attachedSheet?.contentView.map(views)?.compactMap { $0 as? NSTextField }.first(where: \.isEditable)
    }

    func test_playlistPickerStaysUsableUnderAQuestion() async throws {
        let engine = FakeEngine()
        let dump = AppModelPlaylistTests.dump()
        engine.stubPreviewPlaylist(.success(dump))
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "mg.sheet.\(UUID().uuidString)"))
        let locations = TestLocations.make()
        let model = AppModelTestHelpers.makeModel(
            defaults: defaults, logDirectory: locations.logs, engine: engine, locations: locations
        )
        window.contentView = NSHostingView(rootView: Harness(model: model))
        window.makeKeyAndOrderFront(nil)
        await model.resolvePasted(dump.sourceURL)
        try await pollUntil(timeout: 10) { self.sheetField != nil }

        let question = Task { await model.confirm(AppModelDialogs.revealMissingConfirmation()) }
        try await pollUntil { model.pendingConfirmation != nil }
        try await Task.sleep(for: .milliseconds(200))

        XCTAssertEqual(sheetField?.isEnabled, true)
        let sheet = try XCTUnwrap(window.attachedSheet)
        let escape = try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: sheet.windowNumber, context: nil,
            characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}", isARepeat: false, keyCode: 53
        ))
        _ = sheet.performKeyEquivalent(with: escape)

        try await pollUntil { !model.isPlaylistPickerPresented }
        XCTAssertEqual(model.pendingConfirmation?.title, "File moved")
        model.resolveConfirmation(true, suppressFutures: false)
        _ = await question.value
    }

    func test_aPopoverClosesWhenItsPageIsLocked() async throws {
        let probe = DialogContainmentTests.Probe()
        probe.dialogHasField = false
        probe.isPresented = true
        window.contentView = NSHostingView(rootView: PopoverHarness(probe: probe))
        window.makeKeyAndOrderFront(nil)
        try await Task.sleep(for: .milliseconds(100))
        XCTAssertTrue(probe.isPresented)

        probe.dialogHasField = true

        try await pollUntil { !probe.isPresented }
    }

    func test_shareWithoutAWindowReportsTheFailure() {
        var failures: [String] = []
        SharePresenter(contentView: { nil }).share(data: Data(), filename: "x.zip") {
            failures.append($0.localizedDescription)
        }
        XCTAssertEqual(failures, ["There is no window to share from."])
    }
}
