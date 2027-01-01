import Foundation

// What the file name is built from.
public struct MediaFields: Codable, Equatable, Sendable {
    public var title: String
    public var id: String
    public var uploader: String?
    public var uploadDate: String?
    public var extractor: String?
    public var durationSeconds: Int?

    public init(
        title: String,
        id: String,
        uploader: String? = nil,
        uploadDate: String? = nil,
        extractor: String? = nil,
        durationSeconds: Int? = nil
    ) {
        self.title = title
        self.id = id
        self.uploader = uploader
        self.uploadDate = uploadDate
        self.extractor = extractor
        self.durationSeconds = durationSeconds
    }

    // For the preview, which has a checked link and no download report yet.
    public init(metadata: MediaMetadata) {
        self.init(
            title: metadata.title,
            id: Self.id(from: metadata.sourceURL),
            uploader: metadata.uploader,
            uploadDate: metadata.uploadDate,
            extractor: metadata.extractor,
            durationSeconds: metadata.durationSeconds
        )
    }

    private static func id(from url: String) -> String {
        if let match = url
            .firstMatch(of: /(?:youtu\.be\/|youtube\.com\/(?:watch\?v=|embed\/|v\/|shorts\/))([^&?\/]+)/)
        {
            return String(match.output.1)
        }
        if let match = url.firstMatch(of: /([^\/?#]+)(?:[?#]|$)/) {
            return String(match.output.1)
        }
        return "unknown"
    }
}
