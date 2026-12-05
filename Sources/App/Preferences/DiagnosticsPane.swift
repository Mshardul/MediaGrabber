import AppKit
import Foundation
import GrabberKit
import Observation
import SwiftUI

@MainActor
@Observable
final class DiagnosticsPaneModel {
    enum CanaryResult: Equatable {
        case notRun
        case passed
        case failed
    }

    private(set) var canaryResult: CanaryResult = .notRun
    private(set) var reportText: String = ""
    private(set) var lastRunAt: Date?
    private(set) var isRunningCheck = false
    private(set) var latestReport: EnvironmentReport?

    static let emptyPlaceholder = "Not checked yet."

    struct PresentedRow: Equatable {
        let label: String
        let value: String
        let tone: RowTone
    }

    enum RowTone: Equatable {
        case ok, warn, bad, neutral
    }

    var hasReport: Bool {
        lastRunAt != nil
    }

    var presentedRows: [PresentedRow] {
        guard hasReport else { return [] }
        return [
            PresentedRow(label: "Test run", value: canaryValue, tone: canaryTone),
            PresentedRow(label: "Downloader", value: downloaderValue, tone: downloaderTone),
            PresentedRow(label: "Media tools", value: mediaToolsValue, tone: mediaToolsTone)
        ]
    }

    private var canaryValue: String {
        switch canaryResult {
        case .notRun: "not yet run this session"
        case .passed: "passed"
        case .failed: "failed"
        }
    }

    private var canaryTone: RowTone {
        switch canaryResult {
        case .notRun: .neutral
        case .passed: .ok
        case .failed: .bad
        }
    }

    private var downloaderValue: String {
        latestReport?.ytDlp?.version ?? "not found"
    }

    private var downloaderTone: RowTone {
        latestReport?.ytDlp == nil ? .bad : .ok
    }

    private var mediaToolsValue: String {
        latestReport?.ffmpeg?.version ?? "not found"
    }

    private var mediaToolsTone: RowTone {
        latestReport?.ffmpeg == nil ? .bad : .ok
    }

    private let metadataProbe: MetadataProbing
    private let environmentProbe: EnvironmentProbing
    private let sharePresenter: SharePresenting
    private let logReader: LogReading
    private let pasteboardMarker: (String) -> Void

    init(
        metadataProbe: MetadataProbing,
        environmentProbe: EnvironmentProbing,
        sharePresenter: SharePresenting,
        logReader: LogReading,
        pasteboardMarker: @escaping (String) -> Void = { _ in }
    ) {
        self.metadataProbe = metadataProbe
        self.environmentProbe = environmentProbe
        self.sharePresenter = sharePresenter
        self.logReader = logReader
        self.pasteboardMarker = pasteboardMarker
    }

    func runCheck() async {
        isRunningCheck = true
        defer { isRunningCheck = false }
        let probeResult = await metadataProbe.probe(CanaryProbe.url)
        canaryResult = probeResult.isCanarySuccess ? .passed : .failed
        let report = await environmentProbe.probe()
        latestReport = report
        reportText = Self.formatReport(canary: canaryResult, report: report)
        lastRunAt = Date()
    }

    func copyReport() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(reportText, forType: .string)
        pasteboardMarker(reportText)
    }

    func shareDiagnosticBundle() {
        let filename = TempFileCleanup.diagnosticsFilename
        guard let data = try? DiagnosticBundle.build(
            appLogTail: logReader.appLogTail(),
            jobLog: logReader.mostRecentJobLog(),
            report: reportText
        ) else {
            return
        }
        sharePresenter.share(data: data, filename: filename)
        pasteboardMarker(filename)
    }

    private static func formatReport(canary: CanaryResult, report: EnvironmentReport) -> String {
        var lines: [String] = []
        lines.append("Test run: \(canary == .passed ? "passed" : "failed")")
        if let ytDlp = report.ytDlp {
            lines.append("Downloader: \(ytDlp.version)")
        } else {
            lines.append("Downloader: not found")
        }
        if let ffmpeg = report.ffmpeg {
            lines.append("Media tools: \(ffmpeg.version)")
        } else {
            lines.append("Media tools: not found")
        }
        return lines.joined(separator: "\n")
    }
}

private extension Result<MediaMetadata, MetadataError> {
    var isCanarySuccess: Bool {
        if case .success = self {
            return true
        }
        return false
    }
}

struct DiagnosticsPane: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.theme) private var theme

    @State private var model: DiagnosticsPaneModel?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            Text(PreferencesPane.diagnostics.subtitle)
                .font(theme.bodyFont(11.5, .regular))
                .foregroundStyle(theme.palette.dim)
                .padding(.bottom, Spacing.s3)
            Divider().overlay(theme.palette.hair)

            if let model {
                results(model)
                    .screenshotHook("diagnostics.run") { await model.runCheck() }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task {
            if model == nil {
                model = makeModel()
            }
        }
    }

    private func results(_ model: DiagnosticsPaneModel) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            lastRunLine(model)
            if model.hasReport {
                reportRows(model)
                actionButtons(model)
            } else {
                Text(DiagnosticsPaneModel.emptyPlaceholder)
                    .font(theme.bodyFont(13, .regular))
                    .foregroundStyle(theme.palette.dim)
                    .padding(.top, Spacing.s3)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(PreferencesPane.diagnostics.title)
                .font(theme.displayFont(20, .heavy))
                .foregroundStyle(theme.palette.headline)
            Spacer()
            SkinnedPrimaryButton("Run check", enabled: !(model?.isRunningCheck ?? true)) {
                Task { await model?.runCheck() }
            }
        }
        .padding(.bottom, Spacing.s1)
    }

    private func lastRunLine(_ model: DiagnosticsPaneModel) -> some View {
        Text("Last run: \(lastRunText(model.lastRunAt))")
            .font(theme.monoFont(11, .regular))
            .foregroundStyle(theme.palette.faint)
            .padding(.top, Spacing.s3)
    }

    private func lastRunText(_ date: Date?) -> String {
        guard let date else { return "not yet run this session" }
        let now = Date()
        if now.timeIntervalSince(date) < 60 {
            return "just now"
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: now)
    }

    private func reportRows(_ model: DiagnosticsPaneModel) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(model.presentedRows.enumerated()), id: \.offset) { _, row in
                reportRow(row.label, value: row.value, tone: row.tone)
            }
        }
        .padding(.vertical, Spacing.s2)
    }

    private func reportRow(_ key: String, value: String, tone: DiagnosticsPaneModel.RowTone) -> some View {
        HStack {
            Text(key)
                .font(theme.monoFont(12, .regular))
                .foregroundStyle(theme.palette.dim)
            Spacer()
            Text(value)
                .font(theme.monoFont(12, .regular))
                .foregroundStyle(tone.color(theme))
        }
        .padding(.vertical, Spacing.s2)
        .overlay(alignment: .bottom) {
            Rectangle().fill(theme.palette.hair).frame(height: theme.hairlineWidth)
        }
    }

    private func actionButtons(_ model: DiagnosticsPaneModel) -> some View {
        HStack(spacing: Spacing.s2) {
            actionButton("Copy report") { model.copyReport() }
            actionButton("Share diagnostic bundle") { model.shareDiagnosticBundle() }
        }
        .padding(.top, Spacing.s4)
    }

    private func actionButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(theme.displayFont(12, .semibold))
                .foregroundStyle(theme.palette.text)
                .padding(.horizontal, Spacing.s3)
                .padding(.vertical, Spacing.s2)
                .background(theme.palette.panel, in: RoundedRectangle(cornerRadius: theme.chipRadius))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.chipRadius)
                        .stroke(theme.palette.stroke, lineWidth: theme.hairlineWidth)
                )
        }
        .buttonStyle(.plain)
    }

    private func makeModel() -> DiagnosticsPaneModel {
        let ytDlpURL = appModel.latestEnvironmentReport?.ytDlp?.path
        let probe: MetadataProbing = if let ytDlpURL {
            appModel.makeCanaryProbe(ytDlpURL)
        } else {
            UnavailableMetadataProbe()
        }
        return DiagnosticsPaneModel(
            metadataProbe: probe,
            environmentProbe: appModel.envProbe,
            sharePresenter: appModel.sharePresenter,
            logReader: AppLogReader(locations: appModel.locations),
            pasteboardMarker: { [weak appModel] text in appModel?.incomingLinkController?.markAppPasteboardWrite(text) }
        )
    }
}

enum DiagnosticsPrimaryButton {
    static func colors(_ palette: PaletteTokens) -> [Color] {
        [palette.goFillStart, palette.goFillEnd]
    }
}

private extension DiagnosticsPaneModel.RowTone {
    func color(_ theme: Theme) -> Color {
        switch self {
        case .ok: theme.palette.accent
        case .warn: theme.palette.warn
        case .bad: theme.palette.danger
        case .neutral: theme.palette.text
        }
    }
}

// Stands in while yt-dlp's path is unknown; Run check resolves the real path before this would matter.
private struct UnavailableMetadataProbe: MetadataProbing {
    func probe(
        _: String,
        context _: ExtractorContext,
        onWait _: (@Sendable (Date?) -> Void)?
    ) async -> Result<MediaMetadata, MetadataError> {
        .failure(.ytDlpMissing)
    }

    func probePlaylist(_: String, context _: ExtractorContext) async -> Result<PlaylistDump, MetadataError> {
        .failure(.ytDlpMissing)
    }
}
