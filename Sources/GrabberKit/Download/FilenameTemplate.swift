import Foundation

// The one place a finished file is named: preview and publishing both come here.
public enum FilenameTemplate {
    public static let standard = "%(title)s.%(ext)s"

    // In UTF-16 units, which leaves room for " (999)" within the file system's 255.
    private static let maxPartLength = 240

    private static let knownFields: Set = [
        "title", "id", "uploader", "upload_date", "upload_date>%Y-%m-%d", "extractor", "height", "format",
        "language", "ext"
    ]

    // What a field the site did not give reads as.
    private static let missing = "NA"

    // Stand-ins for symbols a file name should not hold.
    private static let standIns: [Character: String] = [
        "/": "\u{29F8}", "\\": "\u{29F9}", "\"": "\u{FF02}", "*": "\u{FF0A}", ":": "\u{FF1A}",
        "<": "\u{FF1C}", ">": "\u{FF1E}", "?": "\u{FF1F}", "|": "\u{FF5C}", "\n": " "
    ]

    public static func isValid(_ template: String) -> Bool {
        let fields = template.matches(of: /%\(([^)]*)\)s/).map { String($0.output.1) }
        return fields.count == template.components(separatedBy: "%(").count - 1
            && fields.allSatisfy(knownFields.contains)
            && (fields.contains("title") || fields.contains("id"))
            && template.hasSuffix(".%(ext)s")
            && !template.hasPrefix("/")
            && !template.split(separator: "/").contains("..")
    }

    private static let listedFields: Set = ["title", "height", "format", "language", "ext"]

    // Whether a playlist listing carries all the format needs, so a name is known before any download.
    public static func isKnownFromListing(_ template: String) -> Bool {
        isValid(template)
            && template.matches(of: /%\(([^)]*)\)s/).allSatisfy { listedFields.contains(String($0.output.1)) }
    }

    public static func validOrStandard(_ template: String) -> String {
        isValid(template) ? template : standard
    }

    static func usable(_ template: String, log: LogWriter?) async -> String {
        if !isValid(template) {
            await log?.log(.filenameFormatReplaced(format: template), level: .warn)
        }
        return validOrStandard(template)
    }

    public static func render(
        _ template: String,
        fields: MediaFields,
        kind: DownloadKind,
        audioLanguage: AudioLanguage,
        fileExtension: String
    ) -> String {
        let values = values(fields, kind: kind, audioLanguage: audioLanguage, fileExtension: fileExtension)
        let filled = template.replacing(/%\(([^)]*)\)s/) { match in
            values[String(match.output.1)] ?? String(match.output.0)
        }
        let parts = filled.split(separator: "/").map(String.init)
        return parts.enumerated().map { index, part in
            let visible = part.hasPrefix(".") ? "_" + part.dropFirst() : part
            let suffix = index == parts.count - 1 && visible.hasSuffix(".\(fileExtension)") ? ".\(fileExtension)" : ""
            return cut(visible, keeping: suffix)
        }
        .joined(separator: "/")
    }

    private static func values(
        _ fields: MediaFields,
        kind: DownloadKind,
        audioLanguage: AudioLanguage,
        fileExtension: String
    ) -> [String: String] {
        let title = sanitize(fields.title)
        return [
            "title": title.trimmingCharacters(in: .whitespaces).isEmpty ? sanitize(fields.id) : title,
            "id": sanitize(fields.id),
            "uploader": fields.uploader.map(sanitize) ?? missing,
            "upload_date": fields.uploadDate.map(sanitize) ?? missing,
            "upload_date>%Y-%m-%d": dashed(fields.uploadDate) ?? missing,
            "extractor": fields.extractor.map(sanitize) ?? missing,
            "height": heightString(for: kind),
            "format": formatString(for: kind),
            "language": sanitize(languageString(for: audioLanguage)),
            "ext": fileExtension
        ]
    }

    // Cuts between characters, never inside one, and keeps the extension.
    private static func cut(_ name: String, keeping suffix: String) -> String {
        guard name.utf16.count > maxPartLength else { return name }
        var room = maxPartLength - suffix.utf16.count
        let stem = name.dropLast(suffix.count).prefix { character in
            room -= character.utf16.count
            return room >= 0
        }
        return stem + suffix
    }

    private static func sanitize(_ value: String) -> String {
        // The colons of a time such as 1:23 become underscores.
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

    private static func heightString(for kind: DownloadKind) -> String {
        switch kind {
        case let .video(maxHeight):
            maxHeight == Int.max ? "best" : "\(maxHeight)"
        case .audio:
            "audio"
        }
    }

    private static func formatString(for kind: DownloadKind) -> String {
        switch kind {
        case let .video(maxHeight):
            maxHeight == Int.max ? "bestvideo" : "\(maxHeight)p"
        case let .audio(format):
            format.rawValue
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
