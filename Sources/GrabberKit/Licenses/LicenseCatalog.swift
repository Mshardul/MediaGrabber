import Foundation

/// One third-party component bundled inside the app.
public struct LicenseEntry: Sendable, Equatable {
    public let id: String
    public let name: String
    public let licenseName: String
    public let summary: String
    public let textFile: String
    public let projectURL: URL

    public init(id: String, name: String, licenseName: String, summary: String, project: String) {
        self.id = id
        self.name = name
        self.licenseName = licenseName
        self.summary = summary
        textFile = "\(id).txt"
        // Every project address is a literal below, so a bad one is a programming error.
        guard let url = URL(string: project) else { preconditionFailure("Bad project address for \(id)") }
        projectURL = url
    }
}

/// Every name in `scripts/tools.lock` maps through `componentID(forLockName:)`, or a unit test fails.
public enum LicenseCatalog {
    public static let entries: [LicenseEntry] = [
        LicenseEntry(
            id: "mediagrabber",
            name: "MediaGrabber",
            licenseName: "MIT-licensed",
            summary: "This app.",
            project: "https://github.com/Mshardul/MediaGrabber"
        ),
        LicenseEntry(
            id: "yt-dlp",
            name: "yt-dlp",
            licenseName: "Unlicense",
            summary: "Downloads the video or audio you asked for, directly from the site.",
            project: "https://github.com/yt-dlp/yt-dlp"
        ),
        LicenseEntry(
            id: "ffmpeg",
            name: "FFmpeg",
            licenseName: "LGPL 2.1 or later",
            summary: "Converts a download into the format you chose.",
            project: "https://ffmpeg.org"
        ),
        LicenseEntry(
            id: "lame",
            name: "LAME",
            licenseName: "LGPL 2.1 or later",
            summary: "Encodes mp3 audio inside FFmpeg.",
            project: "https://lame.sourceforge.io"
        ),
        LicenseEntry(
            id: "node",
            name: "Node",
            licenseName: "MIT",
            summary: "Runs the YouTube check helper that ships inside the app.",
            project: "https://nodejs.org"
        ),
        LicenseEntry(
            id: "shield",
            name: "YouTube check helper",
            licenseName: "GPL 3.0 only",
            summary: "Answers a site's bot check on your Mac.",
            project: "https://github.com/Brainicism/bgutil-ytdlp-pot-provider"
        ),
        LicenseEntry(
            id: "sparkle",
            name: "Sparkle",
            licenseName: "MIT",
            summary: "Checks for and installs app updates.",
            project: "https://sparkle-project.org"
        )
    ]

    /// The catalogue id for a component named in `scripts/tools.lock`.
    public static func componentID(forLockName name: String) -> String? {
        switch name {
        case "yt-dlp", "yt-dlp-license": "yt-dlp"
        case "ffmpeg": "ffmpeg"
        case "lame": "lame"
        case "node": "node"
        case "shield-plugin", "shield-source": "shield"
        case "sparkle-license": "sparkle"
        default: nil
        }
    }
}
