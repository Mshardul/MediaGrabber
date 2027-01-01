import Foundation

// "none" is absent; a codec the site did not report is unknown, which is not the same.
public enum StreamInfo: Codable, Equatable, Sendable {
    case absent
    case codec(String)
    case unknown

    init(reported: String?) {
        switch reported {
        case nil: self = .unknown
        case "none": self = .absent
        case let .some(name): self = .codec(name)
        }
    }
}

public struct SelectedStreams: Codable, Equatable, Sendable {
    public var video: StreamInfo
    public var audio: StreamInfo

    public init(video: StreamInfo, audio: StreamInfo) {
        self.video = video
        self.audio = audio
    }
}

// The lines yt-dlp is told to print about one download.
enum DownloadReport: Equatable {
    case selected(MediaFields, SelectedStreams)
    case postProcessing
    case finished(path: String)

    static let selectedMarker = "MGSEL|"
    static let postProcessingMarker = "MGPOST|"
    static let finishedMarker = "MGFILE|"

    static func parse(_ line: String) -> DownloadReport? {
        if line.hasPrefix(postProcessingMarker) {
            return .postProcessing
        }
        if let selected = decode(SelectedLine.self, from: line, after: selectedMarker) {
            return .selected(selected.fields, selected.streams)
        }
        return decode(FinishedLine.self, from: line, after: finishedMarker).map { .finished(path: $0.filepath) }
    }

    private static func decode<Value: Decodable>(_: Value.Type, from line: String, after marker: String) -> Value? {
        guard line.hasPrefix(marker) else { return nil }
        return try? JSONDecoder().decode(Value.self, from: Data(line.dropFirst(marker.count).utf8))
    }
}

private struct FinishedLine: Decodable {
    var filepath: String
}

private struct SelectedLine: Decodable {
    var title: String?
    var id: String?
    var uploader: String?
    var uploadDate: String?
    var extractor: String?
    var duration: Double?
    var vcodec: String?
    var acodec: String?

    enum CodingKeys: String, CodingKey {
        case title, id, uploader, extractor, duration, vcodec, acodec
        case uploadDate = "upload_date"
    }

    var fields: MediaFields {
        MediaFields(
            title: title ?? "",
            id: id ?? "",
            uploader: uploader,
            uploadDate: uploadDate,
            extractor: extractor,
            durationSeconds: duration.map { Int($0.rounded()) }
        )
    }

    var streams: SelectedStreams {
        SelectedStreams(video: StreamInfo(reported: vcodec), audio: StreamInfo(reported: acodec))
    }
}
