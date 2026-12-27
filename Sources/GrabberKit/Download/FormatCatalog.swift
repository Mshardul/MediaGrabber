import Foundation

public enum FormatAvailability: Sendable, Equatable {
    case unknown
    case listed
}

public struct AudioTrack: Sendable, Equatable, Identifiable, Hashable {
    public let id: String
    public let languageCode: String?
    public let label: String
    public let isOriginal: Bool
    public let isDefault: Bool

    public init(
        id: String,
        languageCode: String?,
        label: String,
        isOriginal: Bool,
        isDefault: Bool
    ) {
        self.id = id
        self.languageCode = languageCode
        self.label = label
        self.isOriginal = isOriginal
        self.isDefault = isDefault
    }
}

public enum FormatCatalog {
    public struct FormatInfo: Sendable, Equatable {
        public let formatId: String
        public let height: Int?
        public let vcodec: String?
        public let acodec: String?
        public let ext: String?
        public let filesize: Int64?
        public let language: String?
        public let formatNote: String?

        public init(
            formatId: String,
            height: Int?,
            vcodec: String?,
            acodec: String?,
            ext: String?,
            filesize: Int64?,
            language: String?,
            formatNote: String?
        ) {
            self.formatId = formatId
            self.height = height
            self.vcodec = vcodec
            self.acodec = acodec
            self.ext = ext
            self.filesize = filesize
            self.language = language
            self.formatNote = formatNote
        }
    }

    struct ParsedFormats {
        var availability: FormatAvailability
        var videoHeights: [Int]
        var audioTracks: [AudioTrack]
        var formatInfos: [FormatInfo]
    }

    static func parseJSONObject(_ object: [String: Any]) -> ParsedFormats {
        guard let raw = object["formats"] else {
            return ParsedFormats(
                availability: .unknown,
                videoHeights: [],
                audioTracks: [],
                formatInfos: []
            )
        }
        guard let formats = raw as? [[String: Any]] else {
            return ParsedFormats(
                availability: .unknown,
                videoHeights: [],
                audioTracks: [],
                formatInfos: []
            )
        }
        return parse(formats: formats)
    }

    // yt-dlp's marks for a YouTube audio track: the original one, and an audio-described one.
    private static let originalPreference = 10
    private static let descriptiveSuffix = "-desc"

    static func parse(formats: [[String: Any]]) -> ParsedFormats {
        let heights = Set(formats.compactMap(videoHeight)).sorted(by: >)
        var formatInfos: [FormatInfo] = []
        let collected = collectAudio(formats: formats, formatInfos: &formatInfos)
        return ParsedFormats(
            availability: .listed,
            videoHeights: heights,
            audioTracks: finalizeTracks(collected),
            formatInfos: formatInfos
        )
    }

    private static func videoHeight(_ row: [String: Any]) -> Int? {
        guard let codec = row["vcodec"] as? String, codec != "none" else { return nil }
        return intValue(row["height"])
    }

    private static func collectAudio(
        formats: [[String: Any]],
        formatInfos: inout [FormatInfo]
    ) -> [(track: AudioTrack, preference: Int)] {
        var seen: Set<String> = []
        var result: [(track: AudioTrack, preference: Int)] = []
        for row in formats {
            let formatId = row["format_id"] as? String ?? ""
            let size = int64Value(row["filesize"]) ?? int64Value(row["filesize_approx"])
            formatInfos.append(FormatInfo(
                formatId: formatId,
                height: intValue(row["height"]),
                vcodec: row["vcodec"] as? String,
                acodec: row["acodec"] as? String,
                ext: row["ext"] as? String,
                filesize: size,
                language: row["language"] as? String,
                formatNote: row["format_note"] as? String
            ))
            guard let track = audioTrack(from: row) else {
                continue
            }
            if seen.contains(track.id) {
                continue
            }
            seen.insert(track.id)
            result.append((track, defaultRank(row)))
        }
        return result
    }

    private static func audioTrack(from row: [String: Any]) -> AudioTrack? {
        guard let codec = row["acodec"] as? String, codec != "none" else { return nil }
        let code = row["language"] as? String
        let note = row["format_note"] as? String ?? ""
        let isOriginal = note.localizedCaseInsensitiveContains("original")
            || intValue(row["language_preference"]) == originalPreference
        return AudioTrack(
            id: "\(code ?? "und")|\(isOriginal ? "orig" : "dub")",
            languageCode: code,
            label: label(code: code, isOriginal: isOriginal),
            isOriginal: isOriginal,
            isDefault: false
        )
    }

    // The site's own default wins; without that mark, yt-dlp's preference decides.
    private static func defaultRank(_ row: [String: Any]) -> Int {
        let note = row["format_note"] as? String ?? ""
        if note.contains("(default)") {
            return Int.max
        }
        return intValue(row["language_preference"]) ?? Int.min
    }

    private static func finalizeTracks(
        _ collected: [(track: AudioTrack, preference: Int)]
    ) -> [AudioTrack] {
        let tracks = collected.map(\.track)
        if tracks.isEmpty || tracks.allSatisfy({ $0.languageCode == nil && !$0.isOriginal }) {
            return [AudioTrack(
                id: "default",
                languageCode: nil,
                label: "Default",
                isOriginal: false,
                isDefault: true
            )]
        }
        return electDefault(collected)
    }

    private static func electDefault(
        _ collected: [(track: AudioTrack, preference: Int)]
    ) -> [AudioTrack] {
        var best = 0
        var index = 1
        while index < collected.count {
            if collected[index].preference > collected[best].preference {
                best = index
            }
            index += 1
        }
        return collected.enumerated().map { index, item in
            AudioTrack(
                id: item.track.id,
                languageCode: item.track.languageCode,
                label: item.track.label,
                isOriginal: item.track.isOriginal,
                isDefault: index == best
            )
        }
    }

    private static func label(code: String?, isOriginal: Bool) -> String {
        guard let code, !code.isEmpty else {
            return isOriginal ? "Default (original)" : "Default"
        }
        let isDescriptive = code.hasSuffix(descriptiveSuffix)
        let language = isDescriptive ? String(code.dropLast(descriptiveSuffix.count)) : code
        // The app is in English, so names do not follow the Mac's language.
        let name = Locale(identifier: "en_US").localizedString(forIdentifier: language) ?? language
        if isDescriptive {
            return name + " (audio description)"
        }
        return isOriginal ? name + " (original)" : name
    }

    private static func intValue(_ any: Any?) -> Int? {
        if let value = any as? Int {
            return value
        }
        if let value = any as? Double {
            return Int(value)
        }
        if let value = any as? NSNumber {
            return value.intValue
        }
        return nil
    }

    private static func int64Value(_ any: Any?) -> Int64? {
        if let value = any as? Int {
            return Int64(value)
        }
        if let value = any as? Double {
            return Int64(value)
        }
        if let value = any as? NSNumber {
            return value.int64Value
        }
        return nil
    }
}

public enum VideoQualityOptions {
    private static let ladder = [2160, 1440, 1080, 720, 480]

    public static func offered(from meta: MediaMetadata) -> [Int] {
        switch meta.formatAvailability {
        case .unknown:
            ladder + [.max]
        case .listed:
            listedOffered(heights: meta.videoHeights)
        }
    }

    public static func seed(preferred: Int, offered: [Int]) -> Int {
        if offered.contains(preferred) {
            return preferred
        }
        return offered.filter { $0 != .max }.max() ?? .max
    }

    private static func listedOffered(heights: [Int]) -> [Int] {
        guard let maxHeight = heights.max() else {
            return [.max]
        }
        return ladder.filter { $0 <= maxHeight } + [.max]
    }
}

public enum AudioLanguageSeed {
    public static func pick(
        tracks: [AudioTrack],
        last: LastAudioLanguage?,
        policy: AudioLanguagePolicy
    ) -> AudioTrack {
        switch policy {
        case .lastUsed:
            if case .original = last, let track = tracks.first(where: \.isOriginal) {
                return track
            }
            if case let .code(code) = last, let track = track(forCode: code, in: tracks) {
                return track
            }
        case .original:
            if let track = tracks.first(where: \.isOriginal) {
                return track
            }
        case .youtubeDefault:
            break
        }
        if let track = tracks.first(where: \.isDefault) {
            return track
        }
        return AudioTrack(
            id: "default",
            languageCode: nil,
            label: "Default",
            isOriginal: false,
            isDefault: true
        )
    }

    /// The language to ask for when the link lists no tracks, as a playlist does.
    public static func withoutTracks(last: LastAudioLanguage?, policy: AudioLanguagePolicy) -> AudioLanguage {
        switch (policy, last) {
        case (.original, _), (.lastUsed, .original): .original
        case let (.lastUsed, .code(code)): .code(code)
        default: .unspecified
        }
    }

    private static func track(forCode code: String, in tracks: [AudioTrack]) -> AudioTrack? {
        if let dub = tracks.first(where: { $0.languageCode == code && !$0.isOriginal }) {
            return dub
        }
        return tracks.first { $0.languageCode == code }
    }
}
