import Foundation

// What ffprobe prints about one file, read with snake-case keys converted.
struct FFprobeReport: Decodable {
    struct Stream: Decodable {
        let codecType: String?
        let codecName: String?
        let height: Int?
        let disposition: [String: Int]?
    }

    struct Format: Decodable {
        let duration: String?
    }

    let format: Format?
    let streams: [Stream]?

    var duration: Double? {
        format?.duration.flatMap(Double.init)
    }

    // A cover picture is stored as a video stream.
    var video: Stream? {
        streams?.first { $0.codecType == "video" && $0.disposition?["attached_pic"] != 1 }
    }

    var audioCodecs: [String] {
        (streams ?? []).filter { $0.codecType == "audio" }.compactMap(\.codecName)
    }

    static func parse(_ json: String) -> FFprobeReport? {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return try? decoder.decode(FFprobeReport.self, from: Data(json.utf8))
    }
}
