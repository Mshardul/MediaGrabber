import Foundation

struct IntegrityResult: Sendable, Equatable {
    let verdict: IntegrityVerdict
    // "720p" for video, nil for audio or an unreadable stream.
    let actualQuality: String?
    let lengthChecked: Bool
}

// Exit 0 is not proof of a file: the streams and length must match what was selected.
struct IntegrityCheck: Sendable {
    private let runner: ProcessRunning
    private let ffprobeURL: URL?
    private let isExecutable: @Sendable (URL) -> Bool

    init(
        runner: ProcessRunning,
        ffprobeURL: URL?,
        isExecutable: @escaping @Sendable (URL) -> Bool = { url in
            FileManager.default.isExecutableFile(atPath: url.path)
        }
    ) {
        self.runner = runner
        self.ffprobeURL = ffprobeURL
        self.isExecutable = isExecutable
    }

    func verify(
        file: URL,
        kind: DownloadKind,
        selected: SelectedStreams?,
        expectedDurationSeconds: Int?
    ) async -> IntegrityResult {
        guard let ffprobeURL, isExecutable(ffprobeURL) else {
            return Self.unchecked(toolsMissing: true)
        }
        let execution = runner.run(ProcessLaunch(
            executableURL: ffprobeURL,
            arguments: [
                "-v", "quiet",
                "-print_format", "json",
                "-show_format", "-show_streams",
                file.path
            ]
        ))
        var stdout = ""
        for await line in execution.lines {
            if case let .stdout(text) = line {
                stdout += text + "\n"
            }
        }
        let result = await execution.result()
        // ffprobe exits with 1 when it read the file and rejected it; other failures say nothing about the file.
        if result.exitCode == 1, !result.wasCancelled {
            return IntegrityResult(verdict: .unplayable, actualQuality: nil, lengthChecked: false)
        }
        guard result.exitCode == 0, let probe = FFprobeReport.parse(stdout),
              expectedDurationSeconds == nil || probe.duration != nil
        else {
            return Self.unchecked(toolsMissing: false)
        }
        let playable = Self.hasSelectedStreams(probe, kind: kind, selected: selected)
            && !Self.isMateriallyShort(probe.duration, of: expectedDurationSeconds)
        return IntegrityResult(
            verdict: playable ? .passed : .unplayable,
            actualQuality: probe.video?.height.map { "\($0)p" },
            lengthChecked: expectedDurationSeconds != nil
        )
    }

    private static func unchecked(toolsMissing: Bool) -> IntegrityResult {
        IntegrityResult(
            verdict: .couldNotCheck(toolsMissing: toolsMissing), actualQuality: nil, lengthChecked: false
        )
    }

    private static func hasSelectedStreams(
        _ probe: FFprobeReport,
        kind: DownloadKind,
        selected: SelectedStreams?
    ) -> Bool {
        switch kind {
        case let .audio(format):
            let codec = switch format {
            case .m4a: "aac"
            case .mp3: "mp3"
            }
            return probe.audioCodecs.contains(codec)
        case .video:
            let video = selected?.video ?? .unknown
            let audio = selected?.audio ?? .unknown
            let namesVideo = if case .codec = video {
                true
            } else {
                false
            }
            let namesAudio = if case .codec = audio {
                true
            } else {
                false
            }
            let needsVideo = namesVideo || (!namesAudio && video != .absent)
            return (!needsVideo || probe.video != nil) && (!namesAudio || !probe.audioCodecs.isEmpty)
        }
    }

    // Materially short means under 95% of expected AND over 10s absolute, so trim drift passes on short and long clips.
    private static func isMateriallyShort(_ actual: Double?, of expected: Int?) -> Bool {
        guard let actual, let expected else { return false }
        return actual < Double(expected) * 0.95 && Double(expected) - actual > 10
    }
}
