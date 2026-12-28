@testable import GrabberKit
@testable import MediaGrabber
import SwiftUI
import TestSupport
import XCTest

@MainActor
final class ConfirmationTests: XCTestCase {
    private final class MemorySuppression: SuppressionStore {
        var keys: Set<String> = []
        func isSuppressed(_ key: String) -> Bool {
            keys.contains(key)
        }

        func setSuppressed(_ key: String) {
            keys.insert(key)
        }

        func reset() {
            keys.removeAll()
        }
    }

    private func makeModel(suppression: SuppressionStore) -> AppModel {
        let defaults = UserDefaults(suiteName: "mg.confirm.\(UUID().uuidString)")!
        return AppModel(
            engine: FakeEngine(),
            prefs: Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads),
            log: LogWriter(directory: URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("mg-confirm-\(UUID().uuidString)")),
            locations: TestLocations.make(),
            defaults: defaults,
            suppression: suppression,
            envProbe: FakeEnvironmentProbe(ready: true)
        )
    }

    private func request(
        cancelTitle: String? = "Cancel",
        destructive: Bool = false,
        suppressionKey: String? = nil
    ) -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Are you sure?",
            message: "This affects your downloads.",
            confirmTitle: "Yes",
            cancelTitle: cancelTitle,
            isDestructive: destructive,
            suppressionKey: suppressionKey
        )
    }

    func test_confirmResolvesToUserChoice() async {
        let model = makeModel(suppression: MemorySuppression())
        let task = Task { await model.confirm(request()) }
        try? await Task.sleep(for: .milliseconds(20))

        XCTAssertNotNil(model.pendingConfirmation)
        model.resolveConfirmation(true, suppressFutures: false)
        let result = await task.value
        XCTAssertTrue(result)
        XCTAssertNil(model.pendingConfirmation)
    }

    func test_confirmResolvesFalse() async {
        let model = makeModel(suppression: MemorySuppression())
        let task = Task { await model.confirm(request()) }
        try? await Task.sleep(for: .milliseconds(20))
        model.resolveConfirmation(false, suppressFutures: false)
        let result = await task.value
        XCTAssertFalse(result)
    }

    func test_suppressedKeyReturnsTrueWithoutShowing() async {
        let suppression = MemorySuppression()
        suppression.keys.insert("dupe")
        let model = makeModel(suppression: suppression)

        let result = await model.confirm(request(suppressionKey: "dupe"))
        XCTAssertTrue(result)
        XCTAssertNil(model.pendingConfirmation)
    }

    func test_confirmWithSuppressCheckbox_persistsSuppression() async {
        let suppression = MemorySuppression()
        let model = makeModel(suppression: suppression)
        let task = Task { await model.confirm(request(suppressionKey: "dupe")) }
        try? await Task.sleep(for: .milliseconds(20))
        model.resolveConfirmation(true, suppressFutures: true)
        _ = await task.value

        XCTAssertTrue(suppression.isSuppressed("dupe"))
    }

    func test_secondQuestionWaitsForTheFirst() async throws {
        let model = makeModel(suppression: MemorySuppression())
        let first = Task { await model.confirm(AppModelDialogs.revealMissingConfirmation()) }
        try await pollUntil { model.pendingConfirmation != nil }
        let second = Task { await model.confirm(request()) }
        try await pollUntil { model.confirmations.count == 2 }

        XCTAssertEqual(model.pendingConfirmation?.title, "File moved")
        model.resolveConfirmation(true, suppressFutures: false)
        XCTAssertEqual(model.pendingConfirmation?.title, "Are you sure?")
        model.resolveConfirmation(false, suppressFutures: false)
        let answers = await (first.value, second.value)
        XCTAssertTrue(answers.0)
        XCTAssertFalse(answers.1)
    }

    func test_questionWaitsForThePasscodeDialog() async throws {
        let model = makeModel(suppression: MemorySuppression())
        model.presentPasscodePrompt(forLink: "https://example.com/rec", wasRejected: false)
        let task = Task { await model.confirm(request()) }
        try await pollUntil { model.confirmations.count == 1 }

        XCTAssertNil(model.pendingConfirmation)
        model.cancelPasscodePrompt()
        XCTAssertEqual(model.pendingConfirmation?.title, "Are you sure?")
        model.resolveConfirmation(false, suppressFutures: false)
        _ = await task.value
    }

    func test_passcodeArrivingWhileAQuestionShowsWaitsForIt() async throws {
        let model = makeModel(suppression: MemorySuppression())
        let first = Task { await model.confirm(AppModelDialogs.revealMissingConfirmation()) }
        try await pollUntil { model.pendingConfirmation != nil }

        model.presentPasscodePrompt(forLink: "https://example.com/rec", wasRejected: false)
        let second = Task { await model.confirm(request()) }
        try await pollUntil { model.confirmations.count == 2 }

        XCTAssertEqual(model.pendingConfirmation?.title, "File moved")
        model.resolveConfirmation(true, suppressFutures: false)
        XCTAssertNil(model.pendingConfirmation)
        XCTAssertTrue(model.isPasscodePromptShown)
        model.cancelPasscodePrompt()
        XCTAssertEqual(model.pendingConfirmation?.title, "Are you sure?")
        model.resolveConfirmation(false, suppressFutures: false)
        _ = await (first.value, second.value)
    }

    func test_dialogPresentedCoversQuestionsAndPasscode() async throws {
        let model = makeModel(suppression: MemorySuppression())
        XCTAssertFalse(model.isDialogPresented)
        model.presentPasscodePrompt(forLink: "https://example.com/rec", wasRejected: false)
        XCTAssertTrue(model.isDialogPresented)
        model.cancelPasscodePrompt()
        let task = Task { await model.confirm(request()) }
        try await pollUntil { model.isDialogPresented }
        model.resolveConfirmation(false, suppressFutures: false)
        _ = await task.value
        XCTAssertFalse(model.isDialogPresented)
    }

    func test_failedDiagnosticsShareIsLoggedAndReported() async throws {
        let locations = TestLocations.make()
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "mg.share.\(UUID().uuidString)"))
        let model = AppModelTestHelpers.makeModel(
            defaults: defaults, logDirectory: locations.logs, locations: locations
        )
        let report = Task { await model.reportShareFailure(CocoaError(.fileWriteOutOfSpace)) }
        try await pollUntil { model.pendingConfirmation != nil }

        XCTAssertEqual(model.pendingConfirmation?.title, "Couldn't share the diagnostics")
        model.resolveConfirmation(true, suppressFutures: false)
        await report.value
        let log = try String(contentsOf: locations.logs.appendingPathComponent("app.log"), encoding: .utf8)
        XCTAssertTrue(log.contains("diagnostics.share_failed"))
    }

    func test_noticeMode_showsOneButton() {
        XCTAssertFalse(request(cancelTitle: nil).showsCancel)
        XCTAssertTrue(request(cancelTitle: "Cancel").showsCancel)
    }

    func test_dialogBuildsInBothThemes() {
        for themeKind in [ThemeKind.tapeDeck, .aurora] {
            _ = Theme(themeKind: themeKind, paletteKind: .auroraMintIris)
            let dialog = ConfirmationDialog(request: request(destructive: true)) { _, _ in }
            _ = dialog.body
        }
    }

    func test_resetSettingsAlwaysAsks() {
        XCTAssertNil(AppModelDialogs.resetSettingsConfirmation().suppressionKey)
    }

    func test_hostReportsNoticeMode() {
        let notice = ConfirmationDialog(request: request(cancelTitle: nil)) { _, _ in }
        XCTAssertFalse(notice.showsCancel)
        let choice = ConfirmationDialog(request: request()) { _, _ in }
        XCTAssertTrue(choice.showsCancel)
    }
}
