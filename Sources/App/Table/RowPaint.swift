import GrabberKit

// What a row draws outside the live columns; any change needs a full reload.
struct RowPaint: Equatable {
    let state: JobState
    let actions: Set<RowAction>
    let statusText: String
    let remarkText: String
    let title: String?
    let thumbnailURL: String?
    let qualityLabel: String

    @MainActor
    static func paints(of items: [VisibleItem]) -> [RowPaint] {
        items.compactMap { item in
            guard case let .child(row) = item else { return nil }
            return RowPaint(
                state: row.snapshot.state,
                actions: row.snapshot.availableActions,
                statusText: row.statusText,
                remarkText: row.remarkText,
                title: row.snapshot.title,
                thumbnailURL: row.snapshot.thumbnailURL,
                qualityLabel: row.qualityLabel
            )
        }
    }
}
