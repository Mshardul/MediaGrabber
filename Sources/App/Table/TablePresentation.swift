import Foundation
import GrabberKit

@MainActor
enum TablePresentation {
    static let emDash = "—"

    enum EmptyStateAction: Equatable {
        case grabLink
        case clearFilters
    }

    struct EmptyStateInfo {
        let heading: String?
        let message: String
        let buttonTitle: String
        let action: EmptyStateAction
        let mood: MotifMood
        let showsHeadings: Bool
    }

    static func emptyStateInfo(
        rowCount: Int,
        visibleCount: Int,
        activeChip: FilterChip,
        columnFilters: [ColumnID: [String]]
    ) -> EmptyStateInfo? {
        guard visibleCount == 0 else { return nil }

        if rowCount == 0 {
            return EmptyStateInfo(
                heading: "No downloads yet",
                message: "Everything you grab is listed here.",
                buttonTitle: "Grab a link",
                action: .grabLink,
                mood: .waiting,
                showsHeadings: false
            )
        }

        if columnFilters.values.contains(where: { !$0.isEmpty }) {
            return EmptyStateInfo(
                heading: "No downloads match",
                message: "Your column filters hide every download here.",
                buttonTitle: "Clear filters",
                action: .clearFilters,
                mood: .clouded,
                showsHeadings: true
            )
        }

        let (heading, message) = chipEmptyContent(for: activeChip)
        return EmptyStateInfo(
            heading: heading,
            message: message,
            buttonTitle: "Grab a link",
            action: .grabLink,
            mood: .resting,
            showsHeadings: false
        )
    }

    private static func chipEmptyContent(for chip: FilterChip) -> (String, String) {
        switch chip {
        case .all:
            ("No downloads yet", "Everything you grab is listed here.")
        case .downloading:
            ("Nothing is downloading", "Downloads in progress show up here.")
        case .done:
            ("Nothing saved yet", "Finished downloads show up here.")
        case .inactive:
            ("Nothing needs attention", "Failed and cancelled downloads show up here.")
        }
    }

    static func hasActiveFilters(
        activeChip: FilterChip,
        columnFilters: [ColumnID: [String]]
    ) -> Bool {
        activeChip != .all || columnFilters.values.contains { !$0.isEmpty }
    }

    static func cellText(for row: RowModel, column: ColumnID) -> String {
        switch column {
        case .status:
            statusDisplay(for: row)
        case .remark:
            remarkDisplay(for: row)
        case .progress:
            progressLabel(for: row)
        case .speed:
            row.speedText.isEmpty ? "" : row.speedText
        case .eta:
            row.etaText.isEmpty ? "" : row.etaText
        case .actions:
            ""
        case .title, .thumbnail, .type, .quality, .size, .site, .addedAt, .finishedAt, .duration,
             .destination, .attempt, .clientUsed:
            dataColumnText(for: row, column: column)
        }
    }

    private static func dataColumnText(for row: RowModel, column: ColumnID) -> String {
        switch column {
        case .title:
            row.snapshot.title ?? row.snapshot.url
        case .type:
            row.typeLabel
        case .quality:
            row.qualityLabel
        case .size:
            row.formattedSize
        case .site:
            row.siteLabel
        case .addedAt:
            dateString(row.snapshot.addedAt)
        case .finishedAt:
            row.snapshot.finishedAt.map(dateString) ?? emDash
        case .duration:
            row.formattedDuration
        case .destination, .attempt, .clientUsed:
            metadataColumnText(for: row, column: column)
        case .thumbnail, .status, .remark, .progress, .speed, .eta, .actions:
            emDash
        }
    }

    private static func metadataColumnText(for row: RowModel, column: ColumnID) -> String {
        switch column {
        case .destination:
            row.snapshot.destFolder.lastPathComponent
        case .attempt:
            row.snapshot.attempt > 0 ? String(row.snapshot.attempt) : emDash
        case .clientUsed:
            row.snapshot.playerClientUsed ?? emDash
        case .title, .thumbnail, .status, .remark, .progress, .speed, .eta, .type, .quality, .size,
             .site, .addedAt, .finishedAt, .duration, .actions:
            emDash
        }
    }

    static func statusDisplay(for row: RowModel) -> String {
        row.statusText
    }

    static func remarkDisplay(for row: RowModel) -> String {
        row.liveRemark()
    }

    static func progressFraction(for snapshot: JobSnapshot) -> Double? {
        switch snapshot.state {
        case .completed:
            1
        case .running, .probing, .paused, .waitingForNetwork, .cooldown, .awaitingNameChoice, .failed, .cancelled:
            snapshot.progress?.fraction
        case .queued:
            nil
        }
    }

    static func progressLabel(for row: RowModel) -> String {
        guard let fraction = progressFraction(for: row.snapshot) else { return "" }
        return "\(Int((fraction * 100).rounded()))%"
    }

    static func isActionEnabled(_ action: RowAction, available: Set<RowAction>) -> Bool {
        available.contains(action)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        return formatter
    }()

    private static func dateString(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }
}
