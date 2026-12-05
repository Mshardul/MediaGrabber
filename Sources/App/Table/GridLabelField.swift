import AppKit

final class VerticallyCenteredTextFieldCell: NSTextFieldCell {
    override func drawingRect(forBounds rect: NSRect) -> NSRect {
        var drawing = super.drawingRect(forBounds: rect)
        let textHeight = cellSize(forBounds: rect).height
        if textHeight < drawing.height {
            drawing.origin.y += (drawing.height - textHeight) / 2
            drawing.size.height = textHeight
        }
        return drawing
    }
}

final class GridLabelField: NSTextField {
    override static var cellClass: AnyClass? {
        get { VerticallyCenteredTextFieldCell.self }
        set {}
    }
}
