import Foundation
import GrabberKit

enum AppModelDialogs {
    static let unsupportedPlaylistLink = "This link isn't a video or a playlist."

    static func duplicateConfirmation(wasCompleted: Bool, canRestart: Bool = false) -> ConfirmationRequest {
        if canRestart {
            ConfirmationRequest(
                title: "Try this one again?",
                message: "It's in your list but didn't finish.",
                confirmTitle: "Restart",
                cancelTitle: "Cancel"
            )
        } else if wasCompleted {
            ConfirmationRequest(
                title: "Download again?",
                message: "You've already downloaded this.",
                confirmTitle: "Download again",
                cancelTitle: "Cancel"
            )
        } else {
            ConfirmationRequest(
                title: "Already in your list",
                message: "This link hasn't finished downloading.",
                confirmTitle: "Download again",
                cancelTitle: "Cancel",
                prefersCancel: true
            )
        }
    }

    static func shareDiagnosticsConfirmation(_ entries: [BundleEntry]) -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Share these files?",
            message: "Zipped into one file.",
            confirmTitle: "Share",
            cancelTitle: "Cancel",
            items: entries.map { entry in
                "\(entry.name), \(max(1, (entry.contents.utf8.count + 999) / 1000)) KB"
            }
        )
    }

    static func licenseMissingNotice() -> ConfirmationRequest {
        notice("Couldn\u{2019}t open the license", "Its text is missing from this copy of MediaGrabber.")
    }

    static func revealMissingConfirmation() -> ConfirmationRequest {
        notice("File moved", "The file is no longer at that location.")
    }

    static func showLogMissingNotice() -> ConfirmationRequest {
        notice("Log unavailable", "This download's log is no longer available.")
    }

    static func incomingLinkBusyConfirmation(url: URL) -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Grab this link?",
            message: url.absoluteString,
            confirmTitle: "Grab",
            cancelTitle: "Not now",
            isDestructive: false,
            suppressionKey: nil
        )
    }

    static func incomingLinkSchemeFailureNotice() -> ConfirmationRequest {
        notice("Couldn\u{2019}t open that link", "The link was missing or not a web address.")
    }

    static func forceStartEvictionConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Start this now?",
            message: "The oldest active download goes back to the queue.",
            confirmTitle: "Start now",
            cancelTitle: "Cancel"
        )
    }

    static func removeConfirmation(count: Int, waiting: Int = 0) -> ConfirmationRequest {
        ConfirmationRequest(
            title: count > 1 ? "Remove \(count) downloads?" : "Remove this download?",
            message: waiting > 0
                ? UninstallCopy.waitingMessage(count: waiting)
                : "Saved files stay. Partial files and logs are deleted.",
            confirmTitle: "Remove",
            cancelTitle: "Cancel",
            isDestructive: true,
            // Losing a finished download is never silenced.
            suppressionKey: count > 1 || waiting > 0 ? nil : "remove-download"
        )
    }

    static func deleteWaitingConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Delete this download?",
            message: "You'll lose this new video. It still needs a name.",
            confirmTitle: "Delete",
            cancelTitle: "Keep",
            isDestructive: true
        )
    }

    static func playlistCancelAllConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Cancel this playlist?",
            message: "Unfinished videos stop. Saved files stay.",
            confirmTitle: "Cancel downloads",
            cancelTitle: "Keep downloading",
            isDestructive: true,
            suppressionKey: "playlist-cancel-all"
        )
    }

    static func sortOverwriteConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Clear sorting?",
            message: "Moving rows turns off sorting.",
            confirmTitle: "Move rows",
            cancelTitle: "Cancel",
            isDestructive: false,
            suppressionKey: nil
        )
    }

    static func batchCancelConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Cancel selected downloads?",
            message: "Unfinished downloads stop. Saved files stay.",
            confirmTitle: "Cancel downloads",
            cancelTitle: "Keep downloading",
            isDestructive: true,
            suppressionKey: "batch-cancel"
        )
    }

    static func moveToApplicationsConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: InstallLocation.moveTitle,
            message: InstallLocation.moveMessage,
            confirmTitle: "Move",
            cancelTitle: "Not now"
        )
    }

    static func alreadyInApplicationsNotice() -> ConfirmationRequest {
        notice(InstallLocation.alreadyThereTitle, InstallLocation.alreadyThereMessage)
    }

    static func moveFailedNotice() -> ConfirmationRequest {
        notice(InstallLocation.moveFailedTitle, InstallLocation.moveFailedMessage)
    }

    static func relaunchFailedNotice() -> ConfirmationRequest {
        notice(InstallLocation.relaunchFailedTitle, InstallLocation.relaunchFailedMessage)
    }

    static func uninstallFailedNotice() -> ConfirmationRequest {
        notice(UninstallCopy.failedTitle, UninstallCopy.failedMessage)
    }

    static func uninstallIncompleteNotice() -> ConfirmationRequest {
        notice(UninstallCopy.manualTitle, UninstallCopy.manualMessage)
    }

    static func shareFailedNotice() -> ConfirmationRequest {
        notice("Couldn't share the diagnostics", "The file to share couldn't be created. Use Copy report instead.")
    }

    static func uninstallConfirmation(unfinished: Int, waiting: Int = 0) -> ConfirmationRequest {
        ConfirmationRequest(
            title: UninstallCopy.confirmTitle,
            message: waiting > 0
                ? UninstallCopy.waitingMessage(count: waiting)
                : UninstallCopy.message(unfinishedCount: unfinished),
            confirmTitle: UninstallCopy.confirmButton,
            cancelTitle: "Cancel",
            isDestructive: true
        )
    }

    static func resetSettingsConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Reset settings?",
            message: "Preferences reset. Downloads and columns stay.",
            confirmTitle: "Reset",
            cancelTitle: "Cancel",
            isDestructive: true,
            suppressionKey: nil
        )
    }

    static func signInSiteConfirmation(siteName: String) -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Use sign-in for this site?",
            message: "MediaGrabber will use your browser sign-in for \(siteName).",
            confirmTitle: "Use sign-in",
            cancelTitle: "Not now",
            isDestructive: false,
            suppressionKey: nil
        )
    }

    static func probeErrorMessage(
        for error: MetadataError,
        shieldStatus: ShieldStatus = .missing,
        isYouTube: Bool = false,
        hostRate: RateState? = nil,
        now: Date = Date()
    ) -> String {
        if error == .hostBlocked {
            return hostBlockedMessage(state: hostRate, now: now)
        }
        if let errorClass = error.failureClass {
            return errorClass.shown(isYouTube: isYouTube, shieldStatus: shieldStatus).presentation.sentence
        }
        return pasteOnlySentences[error] ?? ErrorClass.unknown(raw: "").presentation.sentence
    }

    private static func hostBlockedMessage(state: RateState?, now: Date) -> String {
        if case let .cooldown(until, _) = state {
            let remaining = CountdownFormat.mmss(until: until, now: now)
            return "This site is cooling down. Try again in \(remaining)."
        }
        return "This site is paused. Choose Retry now to continue."
    }

    private static let pasteOnlySentences: [MetadataError: String] = [
        .badURL: "That isn't a web link MediaGrabber can read. Copy the link again.",
        .unsupported: "MediaGrabber can't download from that site. Try a video from another site.",
        .cancelled: "The link check was stopped. Try again.",
        .noVideos: "This playlist has no videos that can be downloaded."
    ]
}

private func notice(_ title: String, _ message: String) -> ConfirmationRequest {
    ConfirmationRequest(title: title, message: message, confirmTitle: "OK", cancelTitle: nil, kind: .warning)
}
