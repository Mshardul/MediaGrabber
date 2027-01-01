import GrabberKit

@MainActor
enum GridCellPresenter {
    static func content(for item: VisibleItem, column: GridColumn, context: PresentationContext) -> CellContent {
        switch item {
        case let .header(group):
            headerContent(for: group, column: column)
        case let .child(row):
            rowContent(for: row, column: column, context: context)
        }
    }

    private static func headerContent(for group: PlaylistGroup, column: GridColumn) -> CellContent {
        guard case let .data(columnID) = column else {
            return .disclosure(groupID: group.id, title: group.title, collapsed: group.isCollapsed)
        }
        switch columnID {
        case .title:
            return .groupTitle(
                title: group.title,
                total: group.totalCount,
                done: group.completedCount,
                rollup: group.rollupFraction
            )
        case .actions:
            return .groupActions(
                groupID: group.id,
                canPause: group.runningCount > 0,
                canRestart: group.restartableCount > 0,
                canCancel: group.cancellableCount > 0
            )
        case .thumbnail, .status, .remark, .progress, .speed, .eta, .type, .quality, .size,
             .site, .addedAt, .finishedAt, .duration, .destination, .attempt, .clientUsed:
            return .empty
        }
    }

    private static func rowContent(
        for row: RowModel,
        column: GridColumn,
        context: PresentationContext
    ) -> CellContent {
        guard case let .data(columnID) = column else {
            return .checkbox(jobID: row.id, selected: context.selectedJobIDs.contains(row.id))
        }
        let state = row.snapshot.state
        switch columnID {
        case .title:
            return .title(
                title: row.snapshot.title ?? "",
                state: state,
                thumbnailURL: row.snapshot.thumbnailURL,
                showThumbnail: context.showThumbnail,
                detail: row.failureReason
            )
        case .status:
            return .status(
                text: TablePresentation.statusDisplay(for: row),
                state: state,
                remark: row.liveRemark(now: context.now)
            )
        case .remark:
            return .text(row.liveRemark(now: context.now), toolTip: nil)
        case .progress:
            return .progress(fraction: TablePresentation.progressFraction(for: row.snapshot), state: state)
        case .actions:
            return .actions(jobID: row.id, available: row.snapshot.availableActions)
        case .thumbnail:
            return .empty
        case .speed, .eta, .type, .quality, .size, .site, .addedAt, .finishedAt, .duration,
             .destination, .attempt, .clientUsed:
            return .text(TablePresentation.cellText(for: row, column: columnID), toolTip: nil)
        }
    }
}
