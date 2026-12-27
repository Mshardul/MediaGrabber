import Foundation
import GrabberKit

struct RunwaySeed: Equatable {
    var mediaType: MediaType
    var videoHeight: Int
    var audioFormat: AudioFormat
    var downloadFolder: URL
}

func runwaySeed(from prefs: Preferences) -> RunwaySeed {
    RunwaySeed(
        mediaType: prefs.startingMediaType,
        videoHeight: prefs.startingVideoHeight,
        audioFormat: prefs.startingAudioFormat,
        downloadFolder: prefs.defaultDownloadFolder
    )
}
