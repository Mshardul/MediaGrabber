import Foundation

// Which media tools the downloader says it found, from its verbose output.
enum MediaToolsReport {
    private static let marker = "[debug] exe versions:"

    // nil when the downloader printed no such line, which says nothing either way.
    static func parse(_ stderr: String) -> (ffmpeg: Bool, ffprobe: Bool)? {
        guard let line = stderr.split(separator: "\n").first(where: { $0.hasPrefix(marker) }) else { return nil }
        let names = line.dropFirst(marker.count).split(separator: ",")
            .compactMap { $0.split(separator: " ").first.map(String.init) }
        return (names.contains("ffmpeg"), names.contains("ffprobe"))
    }
}
