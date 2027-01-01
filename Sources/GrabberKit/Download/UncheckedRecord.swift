import Foundation

// A finished download that could not be checked, kept so Restart checks it without downloading again.
struct UncheckedRecord: Codable, Equatable {
    static let fileName = "unchecked.json"

    var source: String
    var fields: MediaFields
    var streams: SelectedStreams
}
