import AppKit
import GrabberKit

final class GridStatusCellView: NSTableCellView, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?
    private let stateIcon = NSImageView()
    private let spinner = OrbSpinnerView()
    private(set) var cueIcon: IconKind?
    private let label = NSTextField(labelWithString: "")
    private let capsule = NSView()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func draw(_ content: CellContent, tokens: DownloadsGridTokens) {
        guard case let .status(text, state, remark) = content else { return }
        label.stringValue = text
        label.font = tokens.data
        label.textColor = tokens.statusTextColor(for: state)
        toolTip = remark.isEmpty ? nil : remark
        let spoken = GridStatusAccessibility.label(status: text, remark: remark)
        label.setAccessibilityLabel(spoken)
        setAccessibilityLabel(spoken)
        capsule.layer?.backgroundColor = tokens.panel.cgColor
        capsule.layer?.cornerRadius = 10
        let isRunning = state == .running || state == .probing
        cueIcon = isRunning ? nil : state.iconKind
        stateIcon.image = cueIcon.flatMap { IconImage.make($0, theme: tokens.iconTheme, size: .field) }
        stateIcon.isHidden = isRunning
        spinner.isHidden = !isRunning
        if isRunning {
            spinner.checkReducedMotion()
        }
    }

    private func setup() {
        wantsLayer = true
        capsule.wantsLayer = true
        stateIcon.setAccessibilityElement(false)
        capsule.setAccessibilityElement(false)
        spinner.isHidden = true
        label.drawsBackground = false
        label.isBordered = false
        label.lineBreakMode = .byTruncatingTail

        addSubview(capsule)
        capsule.addSubview(stateIcon)
        capsule.addSubview(spinner)
        capsule.addSubview(label)
        capsule.translatesAutoresizingMaskIntoConstraints = false
        stateIcon.translatesAutoresizingMaskIntoConstraints = false
        spinner.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            capsule.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 4),
            capsule.centerYAnchor.constraint(equalTo: centerYAnchor),
            capsule.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -4),
            capsule.heightAnchor.constraint(equalToConstant: 22),

            stateIcon.leadingAnchor.constraint(equalTo: capsule.leadingAnchor, constant: 8),
            stateIcon.centerYAnchor.constraint(equalTo: capsule.centerYAnchor),
            stateIcon.widthAnchor.constraint(equalToConstant: 14),
            stateIcon.heightAnchor.constraint(equalToConstant: 14),

            spinner.centerXAnchor.constraint(equalTo: stateIcon.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: stateIcon.centerYAnchor),
            spinner.widthAnchor.constraint(equalTo: stateIcon.widthAnchor),
            spinner.heightAnchor.constraint(equalTo: stateIcon.heightAnchor),

            label.leadingAnchor.constraint(equalTo: stateIcon.trailingAnchor, constant: 4),
            label.trailingAnchor.constraint(equalTo: capsule.trailingAnchor, constant: -8),
            label.centerYAnchor.constraint(equalTo: capsule.centerYAnchor)
        ])
    }
}
