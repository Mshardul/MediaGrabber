import AppKit
import GrabberKit

enum GridIntent: Equatable {
    case row(UUID, RowAction)
    case group(UUID, PlaylistGroupAction)
    case toggleSelection(UUID)
    case setCollapsed(UUID, Bool)
}

struct CellAppearance: Equatable {
    let kind: ThemeKind
    let palette: PaletteTokens
}

@MainActor
protocol GridCell: NSView {
    var shown: (content: CellContent, appearance: CellAppearance)? { get set }
    var send: ((GridIntent) -> Void)? { get set }
    func draw(_ content: CellContent, tokens: DownloadsGridTokens)
}

extension GridCell {
    // Returns true if the cell had to redraw.
    @discardableResult
    func show(_ content: CellContent, appearance: CellAppearance, tokens: DownloadsGridTokens) -> Bool {
        if let shown, shown.content == content, shown.appearance == appearance {
            return false
        }
        shown = (content, appearance)
        draw(content, tokens: tokens)
        return true
    }
}
