@testable import GrabberKit
@testable import MediaGrabber
import XCTest

@MainActor
final class DialogWordingTests: XCTestCase {
    private struct Row {
        let request: ConfirmationRequest
        let kind: DialogKind
        let title: String
        let message: String
        let cancel: String?
        let confirm: String
    }

    private func assertRows(_ rows: [Row], line: UInt = #line) {
        for row in rows {
            XCTAssertEqual(row.request.kind, row.kind, row.title, line: line)
            XCTAssertEqual(row.request.title, row.title, line: line)
            XCTAssertEqual(row.request.message, row.message, row.title, line: line)
            XCTAssertEqual(row.request.cancelTitle, row.cancel, row.title, line: line)
            XCTAssertEqual(row.request.confirmTitle, row.confirm, row.title, line: line)
        }
    }

    private func notice(_ request: ConfirmationRequest, _ title: String, _ message: String) -> Row {
        Row(request: request, kind: .warning, title: title, message: message, cancel: nil, confirm: "OK")
    }

    func test_passcode() {
        XCTAssertEqual(PasscodeDialog.kind, .info)
        XCTAssertEqual(PasscodeDialog.title, "Enter passcode")
        XCTAssertEqual(PasscodeDialog.message(wasRejected: false), "Enter the passcode the owner gave you.")
        XCTAssertEqual(
            PasscodeDialog.message(wasRejected: true),
            "That passcode didn't work. Check it and try again."
        )
        XCTAssertEqual(PasscodeDialog.cancelTitle, "Cancel")
        XCTAssertEqual(PasscodeDialog.confirmTitle, "Continue")
    }

    func test_questions() {
        assertRows([
            Row(
                request: AppModelDialogs.duplicateConfirmation(wasCompleted: true), kind: .info,
                title: "Download again?", message: "You've already downloaded this.",
                cancel: "Cancel", confirm: "Download again"
            ),
            Row(
                request: AppModelDialogs.duplicateConfirmation(wasCompleted: false), kind: .info,
                title: "Already in your list", message: "This link hasn't finished downloading.",
                cancel: "Cancel", confirm: "Download again"
            ),
            Row(
                request: AppModelDialogs.duplicateConfirmation(wasCompleted: false, canRestart: true), kind: .info,
                title: "Try this one again?", message: "It's in your list but didn't finish.",
                cancel: "Cancel", confirm: "Restart"
            ),
            Row(
                request: AppModelDialogs.forceStartEvictionConfirmation(), kind: .info,
                title: "Start this now?", message: "The oldest active download goes back to the queue.",
                cancel: "Cancel", confirm: "Start now"
            ),
            Row(
                request: AppModelDialogs.signInSiteConfirmation(siteName: "Vimeo"), kind: .info,
                title: "Use sign-in for this site?", message: "MediaGrabber will use your browser sign-in for Vimeo.",
                cancel: "Not now", confirm: "Use sign-in"
            ),
            Row(
                request: AppModelDialogs.sortOverwriteConfirmation(), kind: .info,
                title: "Clear sorting?", message: "Moving rows turns off sorting.",
                cancel: "Cancel", confirm: "Move rows"
            ),
            Row(
                request: AppModelDialogs.moveToApplicationsConfirmation(), kind: .info,
                title: "Move MediaGrabber to Applications?",
                message: "It can't update itself from where it is now.",
                cancel: "Not now", confirm: "Move"
            )
        ])
    }

    func test_onlyAlreadyListedPrefersCancel() {
        XCTAssertTrue(AppModelDialogs.duplicateConfirmation(wasCompleted: false).prefersCancel)
        XCTAssertFalse(AppModelDialogs.duplicateConfirmation(wasCompleted: true).prefersCancel)
        XCTAssertFalse(AppModelDialogs.duplicateConfirmation(wasCompleted: false, canRestart: true).prefersCancel)
    }

    func test_destructiveQuestions() {
        let rows = [
            Row(
                request: AppModelDialogs.removeConfirmation(count: 1), kind: .error,
                title: "Remove this download?", message: "Saved files stay. Partial files and logs are deleted.",
                cancel: "Cancel", confirm: "Remove"
            ),
            Row(
                request: AppModelDialogs.playlistCancelAllConfirmation(), kind: .error,
                title: "Cancel this playlist?", message: "Unfinished videos stop. Saved files stay.",
                cancel: "Keep downloading", confirm: "Cancel downloads"
            ),
            Row(
                request: AppModelDialogs.batchCancelConfirmation(), kind: .error,
                title: "Cancel selected downloads?", message: "Unfinished downloads stop. Saved files stay.",
                cancel: "Keep downloading", confirm: "Cancel downloads"
            ),
            Row(
                request: AppModelDialogs.resetSettingsConfirmation(), kind: .error,
                title: "Reset settings?", message: "Preferences reset. Downloads and columns stay.",
                cancel: "Cancel", confirm: "Reset"
            ),
            Row(
                request: QuitCoordinator.quitConfirmation(), kind: .error,
                title: "Quit MediaGrabber?", message: "Unfinished downloads stay in your list for next time.",
                cancel: "Cancel", confirm: "Quit anyway"
            ),
            Row(
                request: AppModelDialogs.uninstallConfirmation(unfinished: 3), kind: .error,
                title: "Uninstall MediaGrabber?",
                message: "App data is deleted; downloads stay. 3 unfinished downloads stop.",
                cancel: "Cancel", confirm: "Uninstall"
            )
        ]
        assertRows(rows)
        XCTAssertTrue(rows.allSatisfy(\.request.isDestructive))
    }

    func test_notices() {
        assertRows([
            notice(
                AppModelDialogs.revealMissingConfirmation(),
                "File moved", "The file is no longer at that location."
            ),
            notice(
                AppModelDialogs.showLogMissingNotice(),
                "Log unavailable", "This download's log is no longer available."
            ),
            notice(
                AppModelDialogs.incomingLinkSchemeFailureNotice(),
                "Couldn\u{2019}t open that link", "The link was missing or not a web address."
            ),
            notice(
                AppModelDialogs.alreadyInApplicationsNotice(),
                "Already in Applications", "Quit this copy and open the one in Applications."
            ),
            notice(
                AppModelDialogs.moveFailedNotice(),
                "Couldn't move MediaGrabber", "Drag it into your Applications folder."
            ),
            notice(
                AppModelDialogs.relaunchFailedNotice(),
                "MediaGrabber couldn't restart", "Quit MediaGrabber, then open it again from your Applications folder."
            ),
            notice(
                AppModelDialogs.uninstallFailedNotice(),
                "Couldn't remove MediaGrabber", "Its data couldn't be deleted, so it's still installed."
            ),
            notice(
                AppModelDialogs.shareFailedNotice(),
                "Couldn't share the diagnostics", "The file to share couldn't be created. Use Copy report instead."
            ),
            notice(
                AppModelDialogs.uninstallIncompleteNotice(),
                "One step left", "App data is gone. Move the app to the Trash."
            )
        ])
    }

    func test_removeManyStatesTheCount() {
        let request = AppModelDialogs.removeConfirmation(count: 3)
        XCTAssertEqual(request.title, "Remove 3 downloads?")
        XCTAssertEqual(request.message, "Saved files stay. Partial files and logs are deleted.")
        XCTAssertNil(request.suppressionKey)
    }

    func test_uninstallNamesASingleUnfinishedDownload() {
        XCTAssertEqual(
            UninstallCopy.message(unfinishedCount: 1),
            "App data is deleted; downloads stay. 1 unfinished download stops."
        )
    }

    func test_uninstallDropsLastSentenceWhenNothingUnfinished() {
        XCTAssertEqual(
            AppModelDialogs.uninstallConfirmation(unfinished: 0).message,
            "App data is deleted; downloads stay."
        )
    }

    func test_saveFailedQuitKeepsSentencesInDetails() {
        let request = QuitCoordinator.saveFailedConfirmation(["First thing failed.", "Second thing failed."])
        assertRows([Row(
            request: request, kind: .warning,
            title: "Couldn't save before quitting", message: "Quitting now loses your latest changes.",
            cancel: "Cancel", confirm: "Quit anyway"
        )])
        XCTAssertEqual(request.details, "First thing failed. Second thing failed.")
        XCTAssertFalse(request.isDestructive)
    }
}
