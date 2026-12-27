import Foundation

public enum FilenameTemplate {
    public static func apply(
        _ template: String,
        metadata: MediaMetadata,
        kind: DownloadKind,
        audioLanguage: AudioLanguage
    ) -> String {
        var result = template

        result = result.replacingOccurrences(of: "%(title)s", with: sanitize(metadata.title))
        result = result.replacingOccurrences(of: "%(id)s", with: extractID(from: metadata.sourceURL))
        result = result.replacingOccurrences(of: "%(ext)s", with: extensionForKind(kind))
        result = result.replacingOccurrences(of: "%(extractor)s", with: metadata.extractor ?? missing)
        result = result.replacingOccurrences(of: "%(uploader)s", with: metadata.uploader.map(sanitize) ?? missing)
        result = result.replacingOccurrences(
            of: "%(upload_date>%Y-%m-%d)s",
            with: dashed(metadata.uploadDate) ?? missing
        )
        result = result.replacingOccurrences(of: "%(upload_date)s", with: metadata.uploadDate ?? missing)
        result = result.replacingOccurrences(of: "%(height)s", with: heightString(for: kind))
        result = result.replacingOccurrences(of: "%(format)s", with: formatString(for: kind))
        result = result.replacingOccurrences(of: "%(language)s", with: languageString(for: audioLanguage))

        return result
    }

    // What yt-dlp writes for a field the site did not give.
    private static let missing = "NA"

    // The stand-ins yt-dlp uses for symbols a file name should not hold.
    private static let standIns: [Character: String] = [
        "/": "\u{29F8}", "\\": "\u{29F9}", "\"": "\u{FF02}", "*": "\u{FF0A}", ":": "\u{FF1A}",
        "<": "\u{FF1C}", ">": "\u{FF1E}", "?": "\u{FF1F}", "|": "\u{FF5C}", "\n": " "
    ]

    private static func sanitize(_ value: String) -> String {
        // yt-dlp first turns the colons of a time such as 1:23 into underscores.
        let timed = value.replacing(/[0-9]+(?::[0-9]+)+/) { $0.output.replacingOccurrences(of: ":", with: "_") }
        return timed.map { character in
            if let standIn = standIns[character] {
                return standIn
            }
            let isControl = character.unicodeScalars.allSatisfy(CharacterSet.controlCharacters.contains)
            return isControl ? "" : String(character)
        }.joined()
    }

    private static func dashed(_ date: String?) -> String? {
        guard let date, date.count == 8 else { return nil }
        return "\(date.prefix(4))-\(date.dropFirst(4).prefix(2))-\(date.suffix(2))"
    }

    private static func extractID(from url: String) -> String {
        if let regex =
            try? NSRegularExpression(
                pattern: "(?:youtu\\.be/|youtube\\.com/(?:watch\\?v=|embed/|v/|shorts/))([^&?/]+)"
            ),
            let match = regex.firstMatch(in: url, range: NSRange(url.startIndex..., in: url)),
            let range = Range(match.range(at: 1), in: url)
        {
            return String(url[range])
        }
        if let regex = try? NSRegularExpression(pattern: "([^/?#]+)(?:[?#]|$)"),
           let match = regex.firstMatch(in: url, range: NSRange(url.startIndex..., in: url)),
           let range = Range(match.range(at: 1), in: url)
        {
            return String(url[range])
        }
        return "unknown"
    }

    private static func extensionForKind(_ kind: DownloadKind) -> String {
        switch kind {
        case .video:
            "mp4"
        case let .audio(format):
            format.rawValue
        }
    }

    private static func heightString(for kind: DownloadKind) -> String {
        switch kind {
        case let .video(maxHeight):
            if maxHeight == Int.max {
                return "best"
            }
            return "\(maxHeight)"
        case .audio:
            return "audio"
        }
    }

    private static func formatString(for kind: DownloadKind) -> String {
        switch kind {
        case let .video(maxHeight):
            if maxHeight == Int.max {
                return "bestvideo"
            }
            return "\(maxHeight)p"
        case let .audio(format):
            return format.rawValue
        }
    }

    private static func languageString(for audioLanguage: AudioLanguage) -> String {
        switch audioLanguage {
        case .unspecified:
            "default"
        case .original:
            "original"
        case let .code(code):
            code
        }
    }
}
