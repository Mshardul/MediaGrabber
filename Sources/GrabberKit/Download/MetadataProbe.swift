import Foundation

public struct MediaMetadata: Sendable, Equatable {
    public let title: String
    public let durationSeconds: Int?
    public let isPlaylist: Bool
    public let sourceURL: String
    public let thumbnailURL: String?
    public let extractor: String?
    public let formatAvailability: FormatAvailability
    public let videoHeights: [Int]
    public let audioTracks: [AudioTrack]
    public let formatInfos: [FormatCatalog.FormatInfo]
    public let prepared: PreparedInfo?
    public let uploader: String?
    // As yt-dlp gives it: eight digits, year first.
    public let uploadDate: String?

    public init(
        title: String,
        durationSeconds: Int?,
        isPlaylist: Bool,
        sourceURL: String,
        thumbnailURL: String? = nil,
        extractor: String? = nil,
        formatAvailability: FormatAvailability = .unknown,
        videoHeights: [Int] = [],
        audioTracks: [AudioTrack] = [],
        formatInfos: [FormatCatalog.FormatInfo] = [],
        prepared: PreparedInfo? = nil,
        uploader: String? = nil,
        uploadDate: String? = nil
    ) {
        self.title = title
        self.durationSeconds = durationSeconds
        self.isPlaylist = isPlaylist
        self.sourceURL = sourceURL
        self.thumbnailURL = thumbnailURL
        self.extractor = extractor
        self.formatAvailability = formatAvailability
        self.videoHeights = videoHeights
        self.audioTracks = audioTracks
        self.formatInfos = formatInfos
        self.prepared = prepared
        self.uploader = uploader
        self.uploadDate = uploadDate
    }
}

public enum MetadataError: Error, Sendable, Hashable {
    case badURL
    case unsupported
    case unavailable
    case geoBlocked
    case network
    case ytDlpMissing
    case launchFailed
    case malformedOutput
    case botCheck
    case clientRefused
    case ageRestricted
    case `private`
    case cookieReadFailed
    case hostBlocked
    case passcodeRequired
    case passcodeRejected
    case rateLimited
    case forbidden
    case cancelled
    case noVideos
    case unknown(raw: String)

    // One capped line: enough to diagnose from the log without asking the site again.
    public var logReason: String {
        guard case let .unknown(raw) = self else { return "\(self)" }
        return String(raw.prefix { !$0.isNewline }.prefix(300))
    }
}

extension MetadataError {
    // The probe failures that name an ErrorClass one-to-one.
    var matchingErrorClass: ErrorClass? {
        switch self {
        case .botCheck: .botCheck
        case .geoBlocked: .geoBlocked
        case .clientRefused: .sabrGated
        case .forbidden: .forbidden
        case .rateLimited: .rateLimited()
        case .ageRestricted: .ageRestricted
        case .private: .private
        case .cookieReadFailed: .cookieReadFailed
        case .passcodeRequired: .passcodeRequired
        case .passcodeRejected: .passcodeRejected
        default: nil
        }
    }
}

public extension MetadataError {
    // The failure a row would name for this one; nil for those only the paste field can have.
    var failureClass: ErrorClass? {
        switch self {
        case .unavailable: .unavailable
        case .network: .networkDown
        case .ytDlpMissing, .launchFailed: .depMissing
        case .malformedOutput: .unknown(raw: "")
        case let .unknown(raw): .unknown(raw: raw)
        default: matchingErrorClass
        }
    }
}

extension MetadataError {
    // Failures a different YouTube player client may get past; every other failure would repeat.
    var isClientFailure: Bool {
        switch self {
        case .botCheck, .clientRefused, .forbidden: true
        default: false
        }
    }

    // Whether checking the same link again could give a different answer.
    public var canRetry: Bool {
        switch self {
        case .network, .rateLimited, .cancelled, .cookieReadFailed, .botCheck, .clientRefused, .forbidden,
             .malformedOutput, .unknown: true
        default: false
        }
    }
}

public protocol MetadataProbing: Sendable {
    func probe(
        _ url: String,
        context: ExtractorContext,
        onWait: (@Sendable (Date?) -> Void)?
    ) async -> Result<MediaMetadata, MetadataError>
    func probePlaylist(
        _ url: String,
        context: ExtractorContext,
        onWait: (@Sendable (Date?) -> Void)?
    ) async -> Result<PlaylistDump, MetadataError>
}

public extension MetadataProbing {
    func probe(_ url: String, context: ExtractorContext = .none) async -> Result<MediaMetadata, MetadataError> {
        await probe(url, context: context, onWait: nil)
    }

    func probe(_ url: String) async -> Result<MediaMetadata, MetadataError> {
        await probe(url, context: .none, onWait: nil)
    }

    func probePlaylist(_ url: String, context: ExtractorContext = .none) async -> Result<PlaylistDump, MetadataError> {
        await probePlaylist(url, context: context, onWait: nil)
    }
}

actor MetadataProbe: MetadataProbing {
    private let ytDlp: YtDlpLocator
    private let runner: ProcessRunning
    private let bucket: any MetadataTokenBucketing
    private let log: LogWriter?

    // Actors are reentrant across `await`, so chain probes explicitly to serialize.
    private var tail: Task<Void, Never> = Task {}

    init(
        ytDlp: YtDlpLocator,
        runner: ProcessRunning = ProcessRunner(),
        bucket: any MetadataTokenBucketing = UnlimitedMetadataTokenBucket(),
        log: LogWriter? = nil
    ) {
        self.ytDlp = ytDlp
        self.runner = runner
        self.bucket = bucket
        self.log = log
    }

    init(
        ytDlpURL: URL,
        runner: ProcessRunning = ProcessRunner(),
        bucket: any MetadataTokenBucketing = UnlimitedMetadataTokenBucket(),
        log: LogWriter? = nil
    ) {
        self.init(ytDlp: .fixed(ytDlpURL), runner: runner, bucket: bucket, log: log)
    }

    func probe(
        _ url: String,
        context: ExtractorContext = .none,
        onWait: (@Sendable (Date?) -> Void)? = nil
    ) async -> Result<MediaMetadata, MetadataError> {
        await enqueue(onWait: onWait) {
            await self.runProbe(url, context: context)
        }
    }

    func probePlaylist(
        _ url: String,
        context: ExtractorContext = .none,
        onWait: (@Sendable (Date?) -> Void)? = nil
    ) async -> Result<PlaylistDump, MetadataError> {
        await enqueue(onWait: onWait) {
            await self.runPlaylistProbe(url, context: context)
        }
    }

    private func enqueue<Output: Sendable>(
        onWait: (@Sendable (Date?) -> Void)?,
        _ operation: @escaping @Sendable () async -> Result<Output, MetadataError>
    ) async -> Result<Output, MetadataError> {
        let predecessor = tail
        let work = Task { () -> Result<Output, MetadataError> in
            await predecessor.value
            await bucket.acquire(onWait: onWait)
            if Task.isCancelled {
                return .failure(.cancelled)
            }
            return await operation()
        }
        tail = Task { _ = await work.value }
        return await withTaskCancellationHandler {
            await work.value
        } onCancel: {
            work.cancel()
        }
    }

    private func runProbe(
        _ url: String,
        context: ExtractorContext
    ) async -> Result<MediaMetadata, MetadataError> {
        let base = ["-J", "--no-playlist", "--no-update"]
        let output = await runYtDlp(arguments: base + YtDlpArguments.extractorFlags(context: context) + YtDlpArguments
            .target(url))
        let redacted = base + YtDlpArguments.extractorFlags(context: context, redact: true) + YtDlpArguments.target(url)

        if output.result.wasCancelled || Task.isCancelled {
            return .failure(.cancelled)
        }
        let result: Result<MediaMetadata, MetadataError> = if output.result.exitCode == 0 {
            Self.decode(output.stdout, sourceURL: url)
        } else {
            .failure(ProbeFailureClassifier.classify(stderr: output.stderr, exitCode: output.result.exitCode))
        }
        await record(output, argv: redacted, outcome: Self.outcomeName(result))
        return result
    }

    private func runPlaylistProbe(
        _ url: String,
        context: ExtractorContext
    ) async -> Result<PlaylistDump, MetadataError> {
        let base = ["-J", "--flat-playlist", "--no-update"]
        let output = await runYtDlp(arguments: base + YtDlpArguments.extractorFlags(context: context) + YtDlpArguments
            .target(url))
        let redacted = base + YtDlpArguments.extractorFlags(context: context, redact: true) + YtDlpArguments.target(url)

        if output.result.wasCancelled || Task.isCancelled {
            return .failure(.cancelled)
        }
        let result: Result<PlaylistDump, MetadataError> = if output.result.exitCode == 0 {
            PlaylistDump.decode(output.stdout, pasteURL: url)
        } else {
            .failure(ProbeFailureClassifier.classify(stderr: output.stderr, exitCode: output.result.exitCode))
        }
        await record(output, argv: redacted, outcome: Self.outcomeName(result))
        return result
    }

    private func record(_ output: ProbeProcessOutput, argv: [String], outcome: String) async {
        await log?.log(.probeProcess(
            argvRedacted: argv,
            exitCode: output.result.exitCode,
            durationMs: output.durationMs,
            stderrExcerpt: ProbeStderrExcerpt.make(from: output.stderr),
            outcome: outcome
        ))
    }

    private static func outcomeName(_ result: Result<some Any, MetadataError>) -> String {
        switch result {
        case .success: "ok"
        case let .failure(error): error.logReason
        }
    }

    private func runYtDlp(arguments: [String]) async -> ProbeProcessOutput {
        let started = ContinuousClock.now
        let execution = runner.run(ProcessLaunch(
            executableURL: ytDlp.url,
            arguments: arguments,
            environment: BundledYtDlpPlugins.launchEnvironment
        ))
        let textTask = Task {
            await collectText(from: execution.lines)
        }
        let result = await execution.result()
        let text = await textTask.value
        return ProbeProcessOutput(
            stdout: text.stdout,
            stderr: text.stderr,
            result: result,
            durationMs: Int((ContinuousClock.now - started) / .milliseconds(1))
        )
    }

    private func collectText(from lines: AsyncStream<ProcessLine>) async -> ProbeTextOutput {
        var stdout = ""
        var stderr = ""
        for await line in lines {
            switch line {
            case let .stdout(text): stdout += text + "\n"
            case let .stderr(text): stderr += text + "\n"
            }
        }
        return ProbeTextOutput(
            stdout: stdout,
            stderr: stderr
        )
    }

    static func decodeForTest(
        _ stdout: String,
        sourceURL: String
    ) -> Result<MediaMetadata, MetadataError> {
        decode(stdout, sourceURL: sourceURL)
    }

    private static func decode(
        _ stdout: String,
        sourceURL: String
    ) -> Result<MediaMetadata, MetadataError> {
        guard
            let data = stdout.data(using: .utf8),
            let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let title = object["title"] as? String
        else {
            return .failure(.malformedOutput)
        }
        let parsed = FormatCatalog.parseJSONObject(object)
        let extractor = object["extractor"] as? String
        let reusable = extractor.map(PreparedInfo.reusableExtractors.contains) ?? false
        return .success(MediaMetadata(
            title: title,
            durationSeconds: durationSeconds(object),
            isPlaylist: (object["_type"] as? String) == "playlist",
            sourceURL: sourceURL,
            thumbnailURL: ThumbnailURL.from(object),
            extractor: extractor,
            formatAvailability: parsed.availability,
            videoHeights: parsed.videoHeights,
            audioTracks: parsed.audioTracks,
            formatInfos: parsed.formatInfos,
            prepared: reusable ? PreparedInfo(json: stdout, capturedAt: .now) : nil,
            uploader: object["uploader"] as? String,
            uploadDate: object["upload_date"] as? String
        ))
    }

    private static func durationSeconds(_ object: [String: Any]) -> Int? {
        guard let value = object["duration"] else { return nil }
        if let number = value as? Double {
            return Int(number.rounded())
        }
        if let number = value as? Int {
            return number
        }
        if let number = value as? NSNumber {
            return Int(number.doubleValue.rounded())
        }
        return nil
    }
}

private struct ProbeProcessOutput: Sendable {
    var stdout: String
    var stderr: String
    var result: ProcessResult
    var durationMs: Int
}

private struct ProbeTextOutput: Sendable {
    var stdout: String
    var stderr: String
}
