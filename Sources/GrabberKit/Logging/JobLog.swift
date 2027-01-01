import Foundation

// One redacted stdout/stderr transcript per job at <dir>/<id>.log, owned by a single launcher task.
final class JobLog: @unchecked Sendable {
    private let request: DownloadRequest
    private let ytDlpVersion: String
    private let playerClient: String?
    private let command: [String]
    private let cookieSource: String?
    private let fileURL: URL
    private var handle: FileHandle?
    // The first write that failed; the launcher reports it once the transcript is closed.
    private(set) var writeError: Error?

    init(
        id: UUID,
        request: DownloadRequest,
        ytDlpVersion: String,
        playerClient: String? = nil,
        command: [String] = [],
        cookieSource: String? = nil,
        dir: URL
    ) {
        self.command = command
        self.cookieSource = cookieSource
        self.request = request
        self.ytDlpVersion = ytDlpVersion
        self.playerClient = playerClient
        fileURL = dir.appendingPathComponent("\(id.uuidString).log")
    }

    func writeHeader() throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let header = """
        url: \(LogRedaction.redact(request.url))
        request: \(LogRedaction.redact(Self.describe(request)))
        started: \(ISO8601DateFormatter().string(from: Date()))
        yt-dlp: \(ytDlpVersion)
        ffmpeg: \(ManagedTools.ffmpegVersion)
        command: \(LogRedaction.redact(command.joined(separator: " ")))
        cookies: \(cookieSource ?? "none")
        player_client: \(playerClient ?? "-")
        ----
        """
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            try Data().write(to: fileURL)
        }
        let handle = try FileHandle(forWritingTo: fileURL)
        let marker = try handle.seekToEnd() > 0 ? "\n==== next attempt ====\n" : ""
        try handle.write(contentsOf: Data((marker + header + "\n").utf8))
        self.handle = handle
    }

    func append(_ line: ProcessLine) {
        let text: String = switch line {
        case let .stdout(value): LogRedaction.redact(value)
        case let .stderr(value): "[stderr] " + LogRedaction.redact(value)
        }
        do {
            try handle?.write(contentsOf: Data((text + "\n").utf8))
        } catch {
            writeError = writeError ?? error
        }
    }

    func close() {
        do {
            try handle?.close()
        } catch {
            writeError = writeError ?? error
        }
        handle = nil
    }

    // MARK: - Statics

    static func delete(id: UUID, dir: URL) {
        try? FileManager.default.removeItem(at: dir.appendingPathComponent("\(id.uuidString).log"))
    }

    // Keeps the newest `limit` by the job's finishedAt, not file mtime — a restored job's file is old, the job fresh.
    static func evict(
        keepingNewestByFinishedAt jobs: [(id: UUID, finishedAt: Date?)],
        limit: Int = 200,
        dir: URL
    ) {
        let terminal = jobs
            .filter { $0.finishedAt != nil }
            .sorted { ($0.finishedAt ?? .distantPast) > ($1.finishedAt ?? .distantPast) }
        guard terminal.count > limit else { return }
        for job in terminal.dropFirst(limit) {
            delete(id: job.id, dir: dir)
        }
    }

    private static func describe(_ request: DownloadRequest) -> String {
        let kind = switch request.kind {
        case let .video(maxHeight): "video<=\(maxHeight)"
        case let .audio(format): "audio:\(format.rawValue)"
        }
        let container = request.container ?? "-"
        return "\(kind) container=\(container) template=\(request.filenameTemplate) "
            + "dest=\(request.destFolder.path)"
    }
}
