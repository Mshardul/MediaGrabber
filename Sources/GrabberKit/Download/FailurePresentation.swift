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
            ?? "Something went wrong for an unknown reason. Try again, or open the link in your browser."
    }

    // One sentence per problem, read under the paste field and on a row, so it names no site.
    private static let fixedSentences: [String: String] = [
        "rate_limited": "The site is limiting requests. Wait a while, then try again.",
        "geo_blocked": "This video isn't available in your region. Open it in your browser to check.",
        "private": "This video is private. It needs a browser sign-in with access, then try again.",
        "unavailable": "This video is no longer available. Open it in your browser to check.",
        "age_restricted": "This video is age-restricted. It needs a browser sign-in that can watch it, then try again.",
        "network_down": "No internet connection. Check it, then try again.",
        "cookie_read_failed": "Couldn't read your browser's sign-in. Close the browser, then try again.",
        "disk_full": "The disk is full. Free some space, then try again.",
        "permission_denied": "The download folder isn't writable. Allow writing to it, then try again.",
        "access_denied": "macOS refused access to a file. Try again, or open Log for the details.",
        "forbidden": "The site refused this request. Try again, or open the link in your browser.",
        "incomplete": "The download kept ending early. Check your connection, then try again.",
        "dep_missing": "MediaGrabber's downloader can't run. Reinstall MediaGrabber, then try again.",
        "bot_check": "The site didn't accept this request. Wait a while or turn off any VPN, then try again.",
        "sabr_gated": "The site isn't offering a downloadable video for this link. Try again later.",
        "formats_missing": "The quality you picked isn't available. Grab the link again with another quality.",
        "pot_provider_down": "This download couldn't be verified. Fix the check at the top of the window, "
            + "then try again.",
        "passcode_required": "This recording needs a passcode. Choose Enter passcode.",
        "passcode_rejected": "That passcode didn't work. Choose Enter passcode to try again.",
        "media_tools_unavailable": "MediaGrabber's media tools couldn't be used. Reinstall MediaGrabber, "
            + "then try again.",
        "unfinished_file": "The download didn't finish as one playable file. Try again.",
        "file_check_failed": "The saved file couldn't be checked. Try again.",
        "name_too_long": "The file name is too long for this folder. Choose a shorter file name format, "
            + "then try again.",
        "destination_unavailable": "The download folder isn't available. Reconnect its drive, then try again."
    ]

    private static let passcodeKeys: Set<String> = ["passcode_required", "passcode_rejected"]

    // Every failure can be restarted: the cause may be fixed since, and the sentence stays on the row.
    private static func actions(for errorClass: ErrorClass) -> Set<RowAction> {
        passcodeKeys.contains(errorClass.key) ? [.enterPasscode, .retry] : [.retry]
    }
}
