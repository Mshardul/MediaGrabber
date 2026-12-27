import Foundation
import GrabberKit

enum AppModelDialogs {
    static let unsupportedPlaylistLink = "This link isn't a video or a playlist."

    static func duplicateConfirmation(wasCompleted: Bool, canRestart: Bool = false) -> ConfirmationRequest {
        if canRestart {
            ConfirmationRequest(
                title: "Didn't finish",
                message: "This link is in your list but didn't finish.",
                confirmTitle: "Restart",
                cancelTitle: "Cancel"
            )
        } else if wasCompleted {
            ConfirmationRequest(
                title: "Download again?",
                message: "You've already downloaded this.",
                confirmTitle: "Download Again",
                cancelTitle: "Cancel"
            )
        } else {
            ConfirmationRequest(
                title: "Already in your list",
                message: "This link is in your list and hasn't finished.",
                confirmTitle: "Download Again",
                cancelTitle: "Cancel"
            )
        }
    }

    static func revealMissingConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "File moved",
            message: "The file is no longer at that location.",
            confirmTitle: "OK",
            cancelTitle: nil
        )
    }

    static func showLogMissingNotice() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Log unavailable",
            message: "The log for this download is no longer available.",
            confirmTitle: "OK",
            cancelTitle: nil
        )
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
        ConfirmationRequest(
            title: "Couldn\u{2019}t open that link",
            message: "The link was missing or not a web address.",
            confirmTitle: "OK",
            cancelTitle: nil
        )
    }

    static func forceStartEvictionConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Start this now?",
            message: "The oldest download in progress will go back to the queue.",
            confirmTitle: "Start now",
            cancelTitle: "Cancel"
        )
    }

    static func removeConfirmation(isBulk: Bool = false) -> ConfirmationRequest {
        ConfirmationRequest(
            title: isBulk ? "Remove these downloads?" : "Remove this download?",
            message: isBulk
                ? "This deletes them from your list, along with any partial files and logs."
                : "This deletes it from your list, along with any partial file and its log.",
            confirmTitle: "Remove",
            cancelTitle: "Cancel",
            isDestructive: true,
            suppressionKey: isBulk ? nil : "remove-download"
        )
    }

    static func playlistCancelAllConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Cancel this playlist?",
            message: "Videos still waiting or downloading will stop. Files already saved stay.",
            confirmTitle: "Cancel All",
            cancelTitle: "Keep",
            isDestructive: true,
            suppressionKey: "playlist-cancel-all"
        )
    }

    static func sortOverwriteConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Clear sorting?",
            message: "Moving rows turns off column sorting for this session.",
            confirmTitle: "Move Rows",
            cancelTitle: "Cancel",
            isDestructive: false,
            suppressionKey: nil
        )
    }

    static func batchCancelConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Cancel selected downloads?",
            message: "Videos still waiting or downloading will stop. Files already saved stay.",
            confirmTitle: "Cancel",
            cancelTitle: "Keep",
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

    static func okNotice(title: String, message: String) -> ConfirmationRequest {
        ConfirmationRequest(
            title: title,
            message: message,
            confirmTitle: "OK",
            cancelTitle: nil
        )
    }

    static func uninstallConfirmation(activeTitles: [String]) -> ConfirmationRequest {
        ConfirmationRequest(
            title: UninstallCopy.confirmTitle,
            message: UninstallCopy.message(activeTitles: activeTitles),
            confirmTitle: UninstallCopy.confirmButton,
            cancelTitle: "Cancel",
            isDestructive: true
        )
    }

    static func resetSettingsConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Reset settings?",
            message: "All preferences go back to their defaults. "
                + "Your downloads and table columns aren't affected.",
            confirmTitle: "Reset",
            cancelTitle: "Cancel",
            isDestructive: true,
            suppressionKey: nil
        )
    }

    private static func signInMessage(for error: MetadataError, advice: SignInAdvice) -> String {
        if error == .ageRestricted {
            return SignInCopy.sentence(for: .ageRestricted, advice: advice)
                ?? "This video is age-restricted and needs you to be signed in."
        }
        return SignInCopy.sentence(for: .private, advice: advice) ?? "This video is private."
    }

    static func signInSiteConfirmation(siteName: String) -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Use sign-in for this site?",
            message: "Use your signed-in browser for \(siteName)?",
            confirmTitle: "Use sign-in",
            cancelTitle: "Not now",
            isDestructive: false,
            suppressionKey: nil
        )
    }

    static func probeErrorMessage(
        for error: MetadataError,
        vpnActive: Bool = false,
        shieldStatus: ShieldStatus = .missing,
        isYouTube: Bool = false,
        advice: SignInAdvice = .none,
        hostRate: RateState? = nil,
        now: Date = Date()
    ) -> String {
        switch error {
        case .botCheck:
            BotCheckCopy.sentence(
                vpnActive: vpnActive, shieldStatus: shieldStatus, isYouTube: isYouTube, advice: advice
            )
        case .ageRestricted, .private:
            signInMessage(for: error, advice: advice)
        case .hostBlocked:
            hostBlockedMessage(state: hostRate, now: now)
        case .clientRefused:
            "YouTube isn't offering a downloadable video for this link. Try again later."
        default:
            plainProbeMessage(for: error)
        }
    }

    private static func hostBlockedMessage(state: RateState?, now: Date) -> String {
        if case let .cooldown(until, _) = state {
            let remaining = CountdownFormat.mmss(until: until, now: now)
            return "This site is cooling down. Try again in \(remaining)."
        }
        return "This site is paused. Choose Retry now to continue."
    }

    private static func plainProbeMessage(for error: MetadataError) -> String {
        plainProbeSentences[error]
            ?? "Couldn't read the video details. Try again, or open the link in your browser."
    }

    private static let cantRun = "MediaGrabber's downloader can't run. Reinstall MediaGrabber."

    private static let plainProbeSentences: [MetadataError: String] = [
        .badURL: "That isn't a web link MediaGrabber can read. Copy the link again.",
        .unsupported: "MediaGrabber can't download from that site. Try a video from another site.",
        .unavailable: "This video isn't available. Open the link in your browser to check.",
        .geoBlocked: "This video isn't available in your region. Open it in your browser to check.",
        .network: "No internet connection. Check it, then try again.",
        .ytDlpMissing: cantRun,
        .launchFailed: cantRun,
        .cookieReadFailed: "Couldn't read your browser's sign-in. Close the browser, then try again.",
        .passcodeRequired: "This recording needs a passcode. Choose Enter passcode.",
        .passcodeRejected: "That passcode didn't work. Check it and enter it again.",
        .rateLimited: "The site is limiting requests. Wait a few minutes, then try again.",
        .forbidden: "The site refused this request. Try again, or open the link in your browser.",
        .cancelled: "The link check was stopped. Try again.",
        .noVideos: "This playlist has no videos that can be downloaded."
    ]
}
