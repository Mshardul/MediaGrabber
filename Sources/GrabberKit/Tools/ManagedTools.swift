import Foundation

public struct ManagedTools: Sendable {
    public let resourceRoot: URL

    public init(resourceRoot: URL) {
        self.resourceRoot = resourceRoot
    }

    public static func live(bundle: Bundle = .main) -> ManagedTools {
        let resources = bundle.resourceURL ?? bundle.bundleURL.appendingPathComponent("Contents/Resources")
        return ManagedTools(resourceRoot: resources)
    }

    public var bundledYtDlp: URL {
        resourceRoot.appendingPathComponent("Tools/yt-dlp")
    }

    // Matches the pin in scripts/tools.lock; asking the tool would cost a launch per download.
    public static let ffmpegVersion = "7.1.1"

    public var ffmpegURL: URL {
        resourceRoot.appendingPathComponent("Tools/ffmpeg")
    }

    public var ffprobeURL: URL {
        resourceRoot.appendingPathComponent("Tools/ffprobe")
    }

    public var nodeURL: URL {
        resourceRoot.appendingPathComponent("Tools/node")
    }

    public var shieldServer: URL {
        resourceRoot.appendingPathComponent("Shield/server/build/main.js")
    }

    public var shieldPlugin: URL {
        resourceRoot.appendingPathComponent("Shield/plugin.zip")
    }
}
