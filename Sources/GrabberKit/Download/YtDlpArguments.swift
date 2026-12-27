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
        concurrentFragments: Int,
        preparedInfoPath: String? = nil
    ) -> [String] {
        var tuning = tuning
        if preparedInfoPath != nil {
            // The video request follows the link check with no extractor in between to space them.
            tuning.sleepInterval = preparedDownloadWaitSeconds
            tuning.maxSleepInterval = preparedDownloadWaitSeconds
        }
        return baseArgv(for: request, tuning: tuning)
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
        concurrentFragments: Int
    ) -> [String] {
        baseArgv(for: request, tuning: tuning)
            + ["--concurrent-fragments", String(concurrentFragments)]
            + cookieFlags(cookieArgument, redact: true)
            + extractorFlags(context: context, redact: true)
            + globalFlags(options, proxyURL: options.proxyURL.map(maskUserinfo(in:)))
            + target(request.url)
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
        argv += ["-P", request.destFolder.path]
        argv += ["-o", request.filenameTemplate]
        argv += formatSelector(for: request)
        argv += ["--newline", "--progress", "--progress-template", progressTemplate]
        argv += ["--no-playlist"]
        argv += ["--no-warnings"]
        argv += resilienceFlags(tuning)
        return argv
    }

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

    private static func maskUserinfo(in url: String) -> String {
        guard let at = url.firstIndex(of: "@"),
              let scheme = url.range(of: "://"),
              scheme.upperBound < at
        else { return url }
        return String(url[..<scheme.upperBound]) + "***@" + String(url[url.index(after: at)...])
    }

    private static func formatSelector(for request: DownloadRequest) -> [String] {
        switch request.kind {
        case let .video(maxHeight: height):
            var tokens = ["-f", videoSelector(height: height, language: request.audioLanguage)]
            if height == .max {
                tokens += ["-S", "res,ext:mp4:m4a"]
            }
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

    private static func videoSelector(height: Int, language: AudioLanguage) -> String {
        guard height != .max else { return bestSelector(language: language) }
        let unfiltered = "bv*[height<=\(height)][ext=mp4]+ba[ext=m4a]"
            + "/bv*[height<=\(height)]+ba"
            + "/b[height<=\(height)]"
        guard let filter = baFilter(language) else { return unfiltered }
        let preferred = "bv*[height<=\(height)][ext=mp4]+ba[\(filter)][ext=m4a]"
            + "/bv*[height<=\(height)]+ba[\(filter)]"
        return preferred + "/" + unfiltered
    }

    // No height rule: some sites report none. mp4 is only a tie-break, so a taller webm still wins.
    private static func bestSelector(language: AudioLanguage) -> String {
        guard let filter = baFilter(language) else { return "bv*+ba/b" }
        return "bv*+ba[\(filter)]/bv*+ba/b"
    }

    private static func audioFormatFilter(_ language: AudioLanguage) -> [String] {
        guard let filter = baFilter(language) else { return [] }
        return ["-f", "ba[\(filter)]/ba"]
    }
}
