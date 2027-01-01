import Foundation

// What this job delivered. A job is Saved when it has one.
public struct Receipt: Codable, Equatable, Sendable {
    public var file: URL
    public var sizeBytes: Int64
    public var streams: SelectedStreams
    public var quality: String?
    public var lengthChecked: Bool

    public init(file: URL, sizeBytes: Int64, streams: SelectedStreams, quality: String?, lengthChecked: Bool) {
        self.file = file
        self.sizeBytes = sizeBytes
        self.streams = streams
        self.quality = quality
        self.lengthChecked = lengthChecked
    }
}
