import Foundation
import GrabberKit

enum GridColumn: Equatable {
    case selection
    case data(ColumnID)
}

// Everything a cell draws, so equal values mean there is nothing to redraw.
enum CellContent: Equatable {
    case empty
    case text(String, toolTip: String?)
    case title(title: String, state: JobState, thumbnailURL: String?, showThumbnail: Bool, detail: String)
    case status(text: String, state: JobState, remark: String)
    case progress(fraction: Double?, state: JobState)
    case actions(jobID: UUID, available: Set<RowAction>)
    case checkbox(jobID: UUID, selected: Bool)
    case disclosure(groupID: UUID, title: String, collapsed: Bool)
    case groupTitle(title: String, total: Int, done: Int, rollup: Double)
    case groupActions(groupID: UUID, canPause: Bool, canRestart: Bool, canCancel: Bool)

    // What column auto-fit measures for a download row.
    var measuredText: String {
        switch self {
        case let .text(string, _), let .status(string, _, _):
            string
        case let .title(title, _, _, _, _):
            title
        case let .progress(fraction, _):
            fraction.map { "\(Int(($0 * 100).rounded()))%" } ?? ""
        case .actions:
            "…"
        case .empty, .checkbox, .disclosure, .groupTitle, .groupActions:
            ""
        }
    }
}

struct PresentationContext {
    var selectedJobIDs: Set<UUID>
    var showThumbnail: Bool
    var now: Date
}
