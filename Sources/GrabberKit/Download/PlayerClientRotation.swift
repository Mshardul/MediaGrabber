enum PlayerClientRotation {
    static let defaultClient = "default"
    static let bundled = [defaultClient, "tv_simply", "web_embedded"]

    // yt-dlp's own default always leads, so a stale or wrong catalog can never be the only choice.
    static func sequence(from order: [String]) -> [String] {
        var seen: Set<String> = []
        let cleaned = order
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0 != defaultClient && seen.insert($0).inserted }
        return [defaultClient] + cleaned
    }

    static func client(order: [String], burned: Set<String>) -> String {
        let sequence = sequence(from: order)
        return sequence.first { !burned.contains($0) } ?? sequence.last ?? defaultClient
    }
}
