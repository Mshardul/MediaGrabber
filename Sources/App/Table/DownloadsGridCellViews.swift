import AppKit
import GrabberKit

final class GridProgressCellView: NSTableCellView, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?
    private let track = NSView()
    private let fill = NSView()
    private var fillWidth: NSLayoutConstraint?
    private var fraction: CGFloat = 0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func draw(_ content: CellContent, tokens: DownloadsGridTokens) {
        guard case let .progress(value, _) = content else { return }
        let fraction = value.map { CGFloat($0) }
        track.layer?.backgroundColor = tokens.panelHi.cgColor
        track.isHidden = fraction == nil
        fill.isHidden = fraction == nil
        self.fraction = max(0, min(1, fraction ?? 0))
        fill.layer?.backgroundColor = tokens.barFillStart.cgColor
        setAccessibilityLabel("Progress")
        if let fraction {
            let percent = Int((fraction * 100).rounded())
            setAccessibilityValue("\(percent) percent")
        } else {
            setAccessibilityValue("none")
        }
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let width = track.bounds.width * fraction
        fillWidth?.constant = width
    }

    private func setup() {
        wantsLayer = true
        track.wantsLayer = true
        fill.wantsLayer = true
        track.setAccessibilityElement(false)
        fill.setAccessibilityElement(false)
        track.layer?.cornerRadius = 2
        fill.layer?.cornerRadius = 2

        addSubview(track)
        track.addSubview(fill)
        track.translatesAutoresizingMaskIntoConstraints = false
        fill.translatesAutoresizingMaskIntoConstraints = false
        let width = fill.widthAnchor.constraint(equalToConstant: 0)
        fillWidth = width

        NSLayoutConstraint.activate([
            track.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            track.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            track.centerYAnchor.constraint(equalTo: centerYAnchor),
            track.heightAnchor.constraint(equalToConstant: 4),

            fill.leadingAnchor.constraint(equalTo: track.leadingAnchor),
            fill.topAnchor.constraint(equalTo: track.topAnchor),
            fill.bottomAnchor.constraint(equalTo: track.bottomAnchor),
            width
        ])
    }
}

class GridFocusButton: NSButton {
    var onTab: ((Bool) -> Void)?

    // An icon's glow margin must not grow the button past its own size.
    override var alignmentRectInsets: NSEdgeInsets {
        NSEdgeInsetsZero
    }

    override func keyDown(with event: NSEvent) {
        guard event.keyCode == GridKeyboard.tab else {
            super.keyDown(with: event)
            return
        }
        guard let onTab else {
            super.keyDown(with: event)
            return
        }
        onTab(event.modifierFlags.contains(.shift))
    }
}

final class GridActionsCellView: NSTableCellView, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?
    private var buttons: [NSButton] = []
    private var jobID: UUID?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupButtons()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupButtons()
    }

    func draw(_ content: CellContent, tokens: DownloadsGridTokens) {
        guard case let .actions(jobID, available) = content else { return }
        self.jobID = jobID
        for (index, action) in RowAction.displayOrder.enumerated() {
            guard index < buttons.count else { break }
            let button = buttons[index]
            let enabled = TablePresentation.isActionEnabled(action, available: available)
            button.isEnabled = enabled
            button.isHidden = !enabled
            button.image = Self.glyph(for: action, theme: tokens.iconTheme)
            button.layer?.borderWidth = tokens.controlBorderWidth
            button.layer?.borderColor = tokens.stroke.cgColor
            button.layer?.backgroundColor = tokens.panel.cgColor
            button.toolTip = action.accessibilityLabel
            button.setAccessibilityLabel(action.accessibilityLabel)
            button.tag = index
        }
    }

    private func setupButtons() {
        let stack = NSStackView()
        stack.orientation = .horizontal
        stack.spacing = 4
        stack.alignment = .centerY
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -4),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])

        for _ in RowAction.displayOrder {
            let button = GridFocusButton(frame: .zero)
            button.isBordered = false
            button.focusRingType = .default
            button.imagePosition = .imageOnly
            button.setButtonType(.momentaryChange)
            button.target = self
            button.action = #selector(handleAction(_:))
            button.translatesAutoresizingMaskIntoConstraints = false
            button.widthAnchor.constraint(equalToConstant: 27).isActive = true
            button.heightAnchor.constraint(equalToConstant: 27).isActive = true
            button.wantsLayer = true
            let look = GridHeaderCell.sharedTokens
            button.layer?.cornerRadius = 7
            button.layer?.borderWidth = 1
            button.layer?.borderColor = look.stroke.cgColor
            button.layer?.backgroundColor = look.panel.cgColor
            buttons.append(button)
            stack.addArrangedSubview(button)
        }
    }

    private static func glyph(for action: RowAction, theme: Theme) -> NSImage? {
        IconImage.make(action.iconKind, theme: theme, size: .standard)
    }

    @objc
    private func handleAction(_ sender: NSButton) {
        let order = RowAction.displayOrder
        guard sender.tag >= 0, sender.tag < order.count, sender.isEnabled, let jobID else { return }
        send?(.row(jobID, order[sender.tag]))
    }
}

final class GridGroupTitleCellView: NSTableCellView, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?
    private let titleLabel = NSTextField(labelWithString: "")
    private let rollupLabel = NSTextField(labelWithString: "")
    private let track = NSView()
    private let fill = NSView()
    private var fillWidth: NSLayoutConstraint?
    private var fraction: CGFloat = 0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func draw(_ content: CellContent, tokens: DownloadsGridTokens) {
        guard case let .groupTitle(title, total, done, rollup) = content else { return }
        titleLabel.stringValue = title
        titleLabel.font = tokens.body13Semibold
        titleLabel.textColor = tokens.text
        rollupLabel.stringValue = "\(total) items · \(done) done"
        rollupLabel.font = tokens.data
        rollupLabel.textColor = tokens.dim
        track.layer?.backgroundColor = tokens.panelHi.cgColor
        fill.layer?.backgroundColor = tokens.accent.cgColor
        fraction = CGFloat(rollup)
        needsLayout = true
    }

    override func layout() {
        super.layout()
        fillWidth?.constant = track.bounds.width * fraction
    }

    private func setup() {
        wantsLayer = true
        track.wantsLayer = true
        fill.wantsLayer = true
        track.layer?.cornerRadius = 2
        fill.layer?.cornerRadius = 2
        titleLabel.drawsBackground = false
        titleLabel.isBordered = false
        titleLabel.lineBreakMode = .byTruncatingTail
        rollupLabel.drawsBackground = false
        rollupLabel.isBordered = false

        let stack = NSStackView(views: [titleLabel, rollupRow()])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    private func rollupRow() -> NSView {
        let row = NSStackView(views: [rollupLabel, track])
        row.orientation = .horizontal
        row.spacing = 8
        row.alignment = .centerY
        track.translatesAutoresizingMaskIntoConstraints = false
        fill.translatesAutoresizingMaskIntoConstraints = false
        track.addSubview(fill)
        let width = fill.widthAnchor.constraint(equalToConstant: 0)
        fillWidth = width
        NSLayoutConstraint.activate([
            track.widthAnchor.constraint(equalToConstant: 86),
            track.heightAnchor.constraint(equalToConstant: 4),
            fill.leadingAnchor.constraint(equalTo: track.leadingAnchor),
            fill.topAnchor.constraint(equalTo: track.topAnchor),
            fill.bottomAnchor.constraint(equalTo: track.bottomAnchor),
            width
        ])
        return row
    }
}

final class GridGroupActionsCellView: NSTableCellView, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?
    private var groupID: UUID?
    private let pauseButton = GridFocusButton(title: "Pause all", target: nil, action: nil)
    private let retryButton = GridFocusButton(title: "Restart failed", target: nil, action: nil)
    private let cancelButton = GridFocusButton(title: "Cancel all", target: nil, action: nil)

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func draw(_ content: CellContent, tokens: DownloadsGridTokens) {
        guard case let .groupActions(groupID, canPause, canRestart, canCancel) = content else { return }
        self.groupID = groupID
        style(pauseButton, enabled: canPause, tokens: tokens)
        style(retryButton, enabled: canRestart, tokens: tokens)
        style(cancelButton, enabled: canCancel, tokens: tokens)
    }

    private func setup() {
        let stack = NSStackView(views: [pauseButton, retryButton, cancelButton])
        stack.orientation = .horizontal
        stack.spacing = 8
        addSubview(stack)
        stack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
        configure(pauseButton, action: #selector(pauseAll))
        configure(retryButton, action: #selector(retryFailed))
        configure(cancelButton, action: #selector(cancelAll))
    }

    private func configure(_ button: GridFocusButton, action: Selector) {
        button.isBordered = false
        button.focusRingType = .default
        button.setButtonType(.momentaryChange)
        button.target = self
        button.action = action
    }

    private func style(_ button: NSButton, enabled: Bool, tokens: DownloadsGridTokens) {
        button.isEnabled = enabled
        button.font = tokens.body12Medium
        button.contentTintColor = enabled ? tokens.text : tokens.faint
        button.attributedTitle = NSAttributedString(
            string: button.title,
            attributes: [
                .foregroundColor: enabled ? tokens.text : tokens.faint,
                .font: tokens.body12Medium
            ]
        )
    }

    @objc private func pauseAll() {
        perform(.pauseAll)
    }

    @objc private func retryFailed() {
        perform(.retryFailed)
    }

    @objc private func cancelAll() {
        perform(.cancelAll)
    }

    private func perform(_ action: PlaylistGroupAction) {
        guard let groupID else { return }
        send?(.group(groupID, action))
    }
}
