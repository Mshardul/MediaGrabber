import Foundation

enum PublishMode: String, Codable {
    case exclusive, replace, newName
}

// Written into the working folder before the move, so a crash can be told from a finished publish.
struct PublishRecord: Codable, Equatable {
    static let fileName = "publish.json"

    var source: String
    // Relative to the destination folder; the filename format may name subfolders.
    var finalName: String
    var mode: PublishMode
    var sizeBytes: Int64
    var streams: SelectedStreams
    var quality: String?
    var lengthChecked: Bool
    var takenName: String?
    var claimedName: Bool?

    func write(in folder: URL) throws {
        try JSONEncoder().encode(self).write(to: folder.appendingPathComponent(Self.fileName), options: .atomic)
    }

    func receipt(at file: URL) -> Receipt {
        Receipt(file: file, sizeBytes: sizeBytes, streams: streams, quality: quality, lengthChecked: lengthChecked)
    }
}
