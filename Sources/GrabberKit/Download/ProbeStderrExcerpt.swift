import Foundation

// A short, log-safe view of yt-dlp's stderr: the warning and error lines that explain a failure.
enum ProbeStderrExcerpt {
    private static let maxLines = 12
    private static let maxErrorLines = 6
    private static let maxLineLength = 300

    static func make(from stderr: String) -> String {
        let lines = stderr.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
        let errors = lines.indices.filter { lines[$0].hasPrefix("ERROR:") }.suffix(maxErrorLines)
        let warnings = lines.indices.filter { lines[$0].hasPrefix("WARNING:") }
            .prefix(max(0, maxLines - errors.count))
        return (Set(errors).union(warnings))
            .sorted()
            .map { String(lines[$0].prefix(maxLineLength)) }
            .joined(separator: "\n")
    }
}
