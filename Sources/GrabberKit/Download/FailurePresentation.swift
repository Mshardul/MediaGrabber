import Foundation

public struct FailurePresentation: Sendable, Equatable {
    // One plain-English sentence — no error code, no yt-dlp jargon.
    public let sentence: String
    // Row actions offered beyond the always-present remove / openInBrowser / showLog.
    public let offeredActions: Set<RowAction>

    public init(sentence: String, offeredActions: Set<RowAction>) {
        self.sentence = sentence
        self.offeredActions = offeredActions
    }

    public static func `for`(_ errorClass: ErrorClass) -> FailurePresentation {
        FailurePresentation(
            sentence: sentence(for: errorClass),
            offeredActions: actions(for: errorClass)
        )
    }

    private static func sentence(for errorClass: ErrorClass) -> String {
        fixedSentences[errorClass.key]
            ?? "This download failed for an unknown reason. Restart it, or open Log for the details."
    }

    private static let fixedSentences: [String: String] = [
        "rate_limited": "The site is limiting downloads right now. Wait a while, then Restart.",
        "geo_blocked": "This video isn't available in your region. Open it in your browser to check.",
        "private": "This video is private. Open it in your browser to check your access.",
        "unavailable": "This video is no longer available. Open it in your browser to check.",
        "age_restricted": "This video is age-restricted. Sign in with your browser in Preferences, then Restart.",
        "network_down": "No internet connection. Check it, then Restart.",
        "cookie_read_failed": "Couldn't read your browser's sign-in. Close the browser, then Restart.",
        "disk_full": "The disk is full. Free some space, then Restart.",
        "permission_denied": "The download folder isn't writable. Allow writing to it, then Restart.",
        "access_denied": "macOS refused access to a file. Restart, or open Log for the details.",
        "forbidden": "The site refused this download. Restart it, or open the link in your browser.",
        "incomplete": "The download kept ending early. Check your connection, then Restart.",
        "dep_missing": "MediaGrabber's downloader can't run. Reinstall MediaGrabber, then Restart.",
        "bot_check": "Couldn't verify this request. Wait a moment, then Restart.",
        "sabr_gated": "YouTube isn't offering a downloadable video for this link. Restart it later.",
        "formats_missing": "The quality you picked isn't available. Grab the link again with another quality.",
        "pot_provider_down": "The YouTube check is offline. Restart the check at the top of the window, "
            + "then this download.",
        "passcode_required": "This recording needs a passcode. Choose Enter passcode.",
        "passcode_rejected": "That passcode didn't work. Choose Enter passcode to try again."
    ]

    private static let passcodeKeys: Set<String> = ["passcode_required", "passcode_rejected"]

    // Every failure can be restarted: the cause may be fixed since, and the sentence stays on the row.
    private static func actions(for errorClass: ErrorClass) -> Set<RowAction> {
        passcodeKeys.contains(errorClass.key) ? [.enterPasscode, .retry] : [.retry]
    }
}
