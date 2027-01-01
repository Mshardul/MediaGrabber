import Foundation

enum YtDlpArguments {
    static let progressTemplate = "download:MG|%(progress._percent_str)s|"
        + "%(progress._speed_str)s|%(progress._eta_str)s|"
        + "%(progress.downloaded_bytes)s|%(progress.total_bytes)s"

    static func extractorFlags(context: ExtractorContext, redact: Bool = false) -> [String] {
        var flags: [String] = []
        // One token, so a passcode that starts with "-" is read as the flag's value, never as a flag.
        if let passcode = context.videoPassword, !passcode.isEmpty {
            flags += ["--video-password=\(redact ? "<redacted>" : passcode)"]
        }
        // yt-dlp reads a colon-joined value as one path and loads nothing, so each directory gets its own flag.
        for dir in context.pluginDirs {
            flags += ["--plugin-dirs", dir.path]
        }
        if let pot = context.potBaseURL {
            flags += ["--extractor-args", "youtubepot-bgutilhttp:base_url=\(pot.absoluteString)"]
        }
        if let client = context.playerClient {
            flags += ["--extractor-args", "youtube:player_client=\(client)"]
        }
        if let runtime = context.jsRuntimeURL {
            flags += ["--js-runtimes", "node:\(runtime.path)"]
        }
        return flags
    }

    static func build(
        for request: DownloadRequest,
        options: GlobalDownloadOptions = .none,
        tuning: YtDlpTuning = .default,
        cookieArgument: String? = nil,
        context: ExtractorContext = .none,
        ffmpegURL: URL? = nil,
        concurrentFragments: Int,
        preparedInfoPath: String? = nil
    ) -> [String] {
        var tuning = tuning
        if preparedInfoPath != nil {
            // The video request follows the link check with no extractor in between to space them.
            tuning.sleepInterval = preparedDownloadWaitSeconds
            tuning.maxSleepInterval = preparedDownloadWaitSeconds
        }
        return toolFlags(ffmpegURL: ffmpegURL)
            + baseArgv(for: request, tuning: tuning)
            + ["--concurrent-fragments", String(concurrentFragments)]
            + cookieFlags(cookieArgument, redact: false)
            + extractorFlags(context: context)
            + globalFlags(options, proxyURL: options.proxyURL)
            + source(url: request.url, preparedInfoPath: preparedInfoPath)
    }

    private static let preparedDownloadWaitSeconds = 5

    // yt-dlp falls back from saved data to its page only when a download error is allowed to abort.
    private static func source(url: String, preparedInfoPath: String?) -> [String] {
        guard let path = preparedInfoPath else { return target(url) }
        return ["--abort-on-error", "--load-info-json", path]
    }

    // Proxy userinfo is masked in the returned proxy URL; the cookie spec is masked too.
    static func redacted(
        for request: DownloadRequest,
        options: GlobalDownloadOptions = .none,
        tuning: YtDlpTuning = .default,
        cookieArgument: String? = nil,
        context: ExtractorContext = .none,
        ffmpegURL: URL? = nil,
        concurrentFragments: Int
    ) -> [String] {
        toolFlags(ffmpegURL: ffmpegURL)
            + baseArgv(for: request, tuning: tuning)
            + ["--concurrent-fragments", String(concurrentFragments)]
            + cookieFlags(cookieArgument, redact: true)
            + extractorFlags(context: context, redact: true)
            + globalFlags(options, proxyURL: options.proxyURL.map(maskUserinfo(in:)))
            + target(request.url)
    }

    // Outside config and plugins could change what a launch does, so every launch shuts them out.
    static func toolFlags(ffmpegURL: URL?) -> [String] {
        ["--ignore-config", "--no-plugin-dirs"] + (ffmpegURL.map { ["--ffmpeg-location", $0.path] } ?? [])
    }

    // After "--" a link that starts with a dash is still a link, not an option.
    static func target(_ url: String) -> [String] {
        ["--", url]
    }

    private static func cookieFlags(_ argument: String?, redact: Bool) -> [String] {
        guard let argument else { return [] }
        return ["--cookies-from-browser", redact ? "<redacted>" : argument]
    }

    private static func baseArgv(for request: DownloadRequest, tuning: YtDlpTuning) -> [String] {
        var argv: [String] = []
        // A fixed name in the job's own folder: no user folder or format is ever read as a template.
        argv += ["-o", "download.%(ext)s"]
        argv += formatSelector(for: request)
        argv += ["--newline", "--progress", "--progress-template", progressTemplate]
        argv += reportFlags
        argv += ["--no-playlist"]
        argv += resilienceFlags(tuning)
        return argv
    }

    // --print would silence yt-dlp, hiding the warnings the job log keeps.
    private static let reportFlags = [
        "--no-quiet",
        "--print",
        "before_dl:\(DownloadReport.selectedMarker)"
            + "%(.{title,id,uploader,upload_date,extractor,duration,vcodec,acodec})j",
        "--progress-template", "postprocess:\(DownloadReport.postProcessingMarker)",
        "--print", "after_move:\(DownloadReport.finishedMarker)%(.{filepath})j"
    ]

    // Bounded retries so a hard failure exits yt-dlp and reaches the classifier rather than hanging.
    private static func resilienceFlags(_ tuning: YtDlpTuning) -> [String] {
        [
            "--retries", "\(tuning.retries)",
            "--fragment-retries", "\(tuning.fragmentRetries)",
            "--socket-timeout", "\(tuning.socketTimeout)",
            "--retry-sleep", tuning.retrySleep,
            "--throttled-rate", "\(tuning.throttledRateKBps)K",
            "--file-access-retries", "\(tuning.fileAccessRetries)",
            "--sleep-requests", "\(tuning.sleepRequests)",
            "--sleep-interval", "\(tuning.sleepInterval)",
            "--max-sleep-interval", "\(tuning.maxSleepInterval)"
        ]
    }

    private static func globalFlags(
        _ options: GlobalDownloadOptions,
        proxyURL: String?
    ) -> [String] {
        var flags: [String] = []
        if let proxy = proxyURL, !proxy.isEmpty {
            flags += ["--proxy", proxy]
        }
        if options.forceIPv4 {
            flags += ["-4"]
        }
        if options.speedLimitKBps > 0 {
            flags += ["--limit-rate", "\(options.speedLimitKBps)K"]
        }
        return flags
    }

    private static func maskUserinfo(in proxy: String) -> String {
        let start = proxy.range(of: "://")?.upperBound ?? proxy.startIndex
        guard let at = proxy[start...].lastIndex(of: "@") else { return proxy }
        return String(proxy[..<start]) + "***@" + String(proxy[proxy.index(after: at)...])
    }

    private static func formatSelector(for request: DownloadRequest) -> [String] {
        switch request.kind {
        case let .video(maxHeight: height):
            // H.264 wins only among the tallest allowed, so a taller webm still beats a lower mp4.
            var tokens = [
                "-f", videoSelector(height: height, language: request.audioLanguage),
                "-S", "res,vcodec:h264,acodec:m4a"
            ]
            if let container = request.container {
                tokens += ["--merge-output-format", container]
            }
            return tokens
        case let .audio(format: format):
            return audioFormatFilter(request.audioLanguage)
                + ["-x", "--audio-format", format.rawValue]
        }
    }

    private static func baFilter(_ language: AudioLanguage) -> String? {
        switch language {
        case .unspecified: nil
        case .original: "format_note*=original"
        case let .code(code): "language=\(code)"
        }
    }

    // Best quality takes no height rule: some sites report none, which a rule would reject.
    private static func videoSelector(height: Int, language: AudioLanguage) -> String {
        let limit = height == .max ? "" : "[height<=\(height)]"
        let unfiltered = "bv*\(limit)+ba/b\(limit)"
        guard let filter = baFilter(language) else { return unfiltered }
        return "bv*\(limit)+ba[\(filter)]/" + unfiltered
    }

    private static func audioFormatFilter(_ language: AudioLanguage) -> [String] {
        guard let filter = baFilter(language) else { return [] }
        return ["-f", "ba[\(filter)]/ba"]
    }
}
