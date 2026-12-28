import AppKit
@testable import GrabberKit
@testable import MediaGrabber
import SwiftUI
import TestSupport
import XCTest

@MainActor
final class DialogContainmentTests: XCTestCase {
    @Observable
    final class Probe {
        var isPresented = false
        var dialogHasField = true
        var backgroundPresses = 0
        var text = ""
        var dialogText = ""
    }

    private struct Harness: View {
        @Bindable var probe: Probe
        let store: RowStore

        var body: some View {
            VStack {
                TextField("behind", text: $probe.text)
                Button("Behind") { probe.backgroundPresses += 1 }
                    .keyboardShortcut(.defaultAction)
                DownloadsGridView(
                    store: store,
                    liveDisplayTick: 0,
                    columnConfig: .constant(.default),
                    scrollToRowID: .constant(nil),
                    onAction: { _, _ in },
                    onPlaylistGroupAction: { _, _ in },
                    onTogglePlaylistGroupCollapsed: { _, _ in },
                    onRowReorder: { _, _ in },
                    onOpenRow: { _ in }
                )
            }
            .dialogLayer(isPresented: probe.isPresented) {
                if probe.dialogHasField {
                    PrefTextField(text: $probe.dialogText, placeholder: "dialog", role: .body, focusesOnAppear: true)
                }
            }
        }
    }

    private var window: NSWindow!
    private let probe = Probe()

    override func setUp() async throws {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 400),
            styleMask: [.titled], backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: Harness(probe: probe, store: RowStore()))
        window.makeKeyAndOrderFront(nil)
        try await pollUntil { self.field("behind") != nil && self.table != nil }
    }

    override func tearDown() async throws {
        window.close()
        window = nil
    }

    private func views(in view: NSView) -> [NSView] {
        [view] + view.subviews.flatMap(views)
    }

    private func field(_ placeholder: String) -> NSTextField? {
        window.contentView.map(views)?.compactMap { $0 as? NSTextField }
            .first { $0.placeholderString == placeholder }
    }

    private var table: NSTableView? {
        window.contentView.map(views)?.compactMap { $0 as? GridTableView }.first
    }

    private func isEditing(_ placeholder: String) -> Bool {
        guard let field = field(placeholder), let editor = field.currentEditor() else { return false }
        return window.firstResponder === editor
    }

    private func pressReturn() throws {
        let event = try XCTUnwrap(NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil,
            characters: "\r", charactersIgnoringModifiers: "\r", isARepeat: false, keyCode: 36
        ))
        _ = window.performKeyEquivalent(with: event)
    }

    func test_focusLeavesThePageForTheDialog() async throws {
        window.makeFirstResponder(field("behind"))
        XCTAssertTrue(isEditing("behind"))

        probe.isPresented = true

        try await pollUntil { self.isEditing("dialog") }
        XCTAssertFalse(isEditing("behind"))
        XCTAssertEqual(field("behind")?.isEnabled, false)
        XCTAssertEqual(table?.acceptsFirstResponder, false)
    }

    func test_aFocusedTableGivesUpTheKeyboardToADialogWithoutAField() async throws {
        probe.dialogHasField = false
        window.makeFirstResponder(table)
        XCTAssertTrue(window.firstResponder === table)

        probe.isPresented = true

        try await pollUntil { self.window.firstResponder !== self.table }
    }

    func test_returnDoesNotPressAButtonBehind() async throws {
        try pressReturn()
        try await pollUntil { self.probe.backgroundPresses == 1 }

        probe.isPresented = true
        try await pollUntil { self.isEditing("dialog") }
        try pressReturn()
        try await Task.sleep(for: .milliseconds(100))

        XCTAssertEqual(probe.backgroundPresses, 1)
    }

    func test_pageWorksAgainAfterTheDialogCloses() async throws {
        probe.isPresented = true
        try await pollUntil { self.field("behind")?.isEnabled == false }

        probe.isPresented = false

        try await pollUntil { self.field("behind")?.isEnabled == true && self.table?.acceptsFirstResponder == true }
    }
}
