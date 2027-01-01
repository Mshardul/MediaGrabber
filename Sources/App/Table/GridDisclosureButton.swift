import AppKit

final class GridDisclosureButton: GridFocusButton, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?
    private var intent: GridIntent?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func draw(_ content: CellContent, tokens: DownloadsGridTokens) {
        guard case let .disclosure(groupID, title, collapsed) = content else { return }
        intent = .setCollapsed(groupID, !collapsed)
        let kind: IconKind = collapsed ? .disclosureClosed : .disclosureOpen
        image = IconImage.make(kind, theme: tokens.iconTheme, size: .extraSmall)
        setAccessibilityLabel(collapsed ? "Expand \(title)" : "Collapse \(title)")
    }

    private func setup() {
        isBordered = false
        imagePosition = .imageOnly
        setButtonType(.momentaryChange)
        focusRingType = .default
        target = self
        action = #selector(press)
    }

    @objc
    private func press() {
        guard let intent else { return }
        send?(intent)
    }
}
