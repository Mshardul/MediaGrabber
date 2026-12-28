import GrabberKit
import SwiftUI

struct DownloadsTable: View {
    @Bindable var store: RowStore
    @Binding var columnConfig: ColumnConfig
    @Binding var scrollToRowID: UUID?
    let onAction: (UUID, RowAction) -> Void
    let onBatchAction: (RowAction) -> Void
    let onClearSelection: () -> Void
    let onPlaylistGroupAction: (UUID, PlaylistGroupAction) -> Void
    let onTogglePlaylistGroupCollapsed: (UUID, Bool) -> Void
    let onRowReorder: (Int, Int) -> Void
    let onOpenRow: (UUID) -> Void
    let onGrabLink: () -> Void

    @Environment(\.theme) private var theme

    // The grid is AppKit. Reading these strings here is what makes SwiftUI redraw speed, ETA, and the bar.
    private var progressDisplayMark: Int {
        var mark = 0
        for row in store.rows {
            mark &+= row.speedText.hashValue
            mark &+= row.etaText.hashValue
            mark &+= Int((row.snapshot.progress?.fraction ?? 0) * 10000)
        }
        return mark
    }

    private var visibleColumns: [ColumnID] {
        columnConfig.orderedVisibleColumns()
    }

    private var tableWidth: CGFloat {
        ColumnMetrics.totalWidth(for: visibleColumns, config: columnConfig)
            + DownloadsGridColumns.selectionWidth
    }

    private var selectedSnapshots: [JobSnapshot] {
        let ids = store.selectedJobIDs
        return store.rows.compactMap { row in
            ids.contains(row.id) ? row.snapshot : nil
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ColumnsMenu(store: store, columnConfig: $columnConfig)
                .padding(.horizontal, Spacing.s4)
                .padding(.bottom, Spacing.s2)

            SelectionBar(
                selectedCount: store.selectedJobIDs.count,
                verbs: BatchEligibility.offeredVerbs(snapshots: selectedSnapshots),
                onAction: onBatchAction,
                onClear: onClearSelection
            )

            if let emptyInfo = emptyStateInfo {
                emptyTableBody(emptyInfo)
            } else {
                DownloadsGridView(
                    store: store,
                    liveDisplayTick: progressDisplayMark,
                    columnConfig: $columnConfig,
                    scrollToRowID: $scrollToRowID,
                    onAction: onAction,
                    onPlaylistGroupAction: onPlaylistGroupAction,
                    onTogglePlaylistGroupCollapsed: onTogglePlaylistGroupCollapsed,
                    onRowReorder: onRowReorder,
                    onOpenRow: onOpenRow
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private func emptyTableBody(_ info: TablePresentation.EmptyStateInfo) -> some View {
        VStack(spacing: Spacing.s4) {
            if info.showsHeadings {
                ScrollView(.horizontal, showsIndicators: true) {
                    emptyHeaderRow
                        .frame(width: tableWidth)
                }
            }

            VStack(spacing: Spacing.s3) {
                MotifView(isActive: info.mood == .searching, size: 80, mood: info.mood)

                if let heading = info.heading {
                    Text(heading)
                        .textRole(.sectionHeading)
                        .foregroundStyle(theme.palette.text)
                        .multilineTextAlignment(.center)
                }

                Text(info.message)
                    .textRole(.body)
                    .foregroundStyle(theme.palette.faint)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 400)

                Button(info.buttonTitle) { runEmptyStateAction(info.action) }
                    .appButton(.main, height: .large)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .padding(.bottom, 80)
        }
        .frame(maxHeight: .infinity)
    }

    private func runEmptyStateAction(_ action: TablePresentation.EmptyStateAction) {
        switch action {
        case .grabLink:
            onGrabLink()
        case .clearFilters:
            store.clearFilters(updating: &columnConfig)
        }
    }

    private var emptyStateInfo: TablePresentation.EmptyStateInfo? {
        TablePresentation.emptyStateInfo(
            rowCount: store.rows.count,
            visibleCount: store.visibleItems.count,
            activeChip: store.activeChip,
            columnFilters: columnConfig.columnFilters
        )
    }

    private var emptyHeaderRow: some View {
        HStack(spacing: 0) {
            Color.clear
                .frame(width: DownloadsGridColumns.selectionWidth)
            ForEach(visibleColumns, id: \.self) { column in
                Text(ColumnMetrics.title(for: column))
                    .textRole(.tableHeader)
                    .foregroundStyle(theme.palette.dim)
                    .lineLimit(1)
                    .frame(
                        width: ColumnMetrics.resolvedWidth(for: column, config: columnConfig),
                        alignment: .leading
                    )
                    .padding(.horizontal, Spacing.s2)
            }
        }
        .padding(.vertical, Spacing.s2)
        .background(theme.palette.panelSolid)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(theme.palette.hair)
                .frame(height: theme.hairlineWidth)
        }
    }
}
