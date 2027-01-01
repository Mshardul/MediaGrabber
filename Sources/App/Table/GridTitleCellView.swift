import AppKit
import GrabberKit

final class GridTitleCellView: NSTableCellView, GridCell {
    var shown: (content: CellContent, appearance: CellAppearance)?
    var send: ((GridIntent) -> Void)?
    private let stateIcon = NSImageView()
    private(set) var cueIcon: IconKind?
    private let thumbnail = GridThumbnailView()
    private let label = NSTextField(labelWithString: "")
    private let spinner = OrbSpinnerView()
    private var labelLeadingToThumbnail: NSLayoutConstraint!
    private var labelLeadingToIcon: NSLayoutConstraint!

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func draw(_ content: CellContent, tokens: DownloadsGridTokens) {
        guard case let .title(title, state, thumbnailURL, showThumbnail, detail) = content else { return }
        label.stringValue = title
        label.font = tokens.cell
        label.textColor = tokens.text
        label.toolTip = detail.isEmpty ? title : title + "\n" + detail
        cueIcon = state.iconKind
        stateIcon.image = IconImage.make(state.iconKind, theme: tokens.iconTheme, size: .mark)
        stateIcon.setAccessibilityLabel(state.iconLabel)
        spinner.setAccessibilityLabel(state.iconLabel)

        let isRunning = state == .running || state == .probing
        spinner.isHidden = !isRunning
        stateIcon.isHidden = isRunning
        if isRunning {
            spinner.checkReducedMotion()
        }

        thumbnail.isHidden = !showThumbnail
        labelLeadingToThumbnail.isActive = showThumbnail
        labelLeadingToIcon.isActive = !showThumbnail
        if showThumbnail {
            thumbnail.apply(url: thumbnailURL, tokens: tokens)
        }
    }

    private func setup() {
        stateIcon.setAccessibilityElement(true)
        stateIcon.setAccessibilityRole(.image)
        spinner.setAccessibilityElement(true)
        spinner.setAccessibilityRole(.image)
        label.drawsBackground = false
        label.isBordered = false
        label.lineBreakMode = .byTruncatingTail

        spinner.isHidden = true
        thumbnail.isHidden = true

        addSubview(stateIcon)
        addSubview(thumbnail)
        addSubview(label)
        addSubview(spinner)
        stateIcon.translatesAutoresizingMaskIntoConstraints = false
        thumbnail.translatesAutoresizingMaskIntoConstraints = false
        label.translatesAutoresizingMaskIntoConstraints = false
        spinner.translatesAutoresizingMaskIntoConstraints = false

        labelLeadingToThumbnail = label.leadingAnchor.constraint(
            equalTo: thumbnail.trailingAnchor, constant: 6
        )
        labelLeadingToIcon = label.leadingAnchor.constraint(
            equalTo: stateIcon.trailingAnchor, constant: 6
        )
        labelLeadingToIcon.isActive = true

        NSLayoutConstraint.activate([
            stateIcon.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 8),
            stateIcon.centerYAnchor.constraint(equalTo: centerYAnchor),
            stateIcon.widthAnchor.constraint(equalToConstant: 16),
            stateIcon.heightAnchor.constraint(equalToConstant: 16),

            thumbnail.leadingAnchor.constraint(equalTo: stateIcon.trailingAnchor, constant: 6),
            thumbnail.centerYAnchor.constraint(equalTo: centerYAnchor),
            thumbnail.widthAnchor.constraint(equalToConstant: 52),
            thumbnail.heightAnchor.constraint(equalToConstant: 30),

            spinner.centerXAnchor.constraint(equalTo: stateIcon.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: centerYAnchor),
            spinner.widthAnchor.constraint(equalToConstant: 14),
            spinner.heightAnchor.constraint(equalToConstant: 14),

            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -4),
            label.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }
}

// Loads a page picture off the main thread; a nil or failed load shows a plain placeholder.
final class GridThumbnailView: NSView {
    private static let cache: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 256
        return cache
    }()

    private let imageView = NSImageView()
    private let placeholder = NSView()
    private var currentURL: String?
    private var loadToken = UUID()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setup()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setup()
    }

    func apply(url: String?, tokens: DownloadsGridTokens) {
        placeholder.layer?.backgroundColor = tokens.panel.cgColor
        placeholder.layer?.borderColor = tokens.stroke.cgColor
        guard url != currentURL else { return }
        currentURL = url
        loadToken = UUID()
        let token = loadToken
        imageView.image = nil
        placeholder.isHidden = false

        guard let url, let parsed = URL(string: url) else { return }
        if let cached = Self.cache.object(forKey: url as NSString) {
            imageView.image = cached
            placeholder.isHidden = true
            return
        }
        URLSession.shared.dataTask(with: parsed) { data, _, _ in
            guard let data, let image = NSImage(data: data) else { return }
            Self.cache.setObject(image, forKey: url as NSString)
            DispatchQueue.main.async { [weak self] in
                guard let self, loadToken == token else { return }
                imageView.image = image
                placeholder.isHidden = true
            }
        }.resume()
    }

    private func setup() {
        wantsLayer = true
        setAccessibilityHidden(true)
        placeholder.wantsLayer = true
        placeholder.layer?.cornerRadius = 4
        placeholder.layer?.borderWidth = 1
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.wantsLayer = true
        imageView.layer?.cornerRadius = 4
        imageView.layer?.masksToBounds = true

        addSubview(placeholder)
        addSubview(imageView)
        placeholder.translatesAutoresizingMaskIntoConstraints = false
        imageView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            placeholder.leadingAnchor.constraint(equalTo: leadingAnchor),
            placeholder.trailingAnchor.constraint(equalTo: trailingAnchor),
            placeholder.topAnchor.constraint(equalTo: topAnchor),
            placeholder.bottomAnchor.constraint(equalTo: bottomAnchor),
            imageView.leadingAnchor.constraint(equalTo: leadingAnchor),
            imageView.trailingAnchor.constraint(equalTo: trailingAnchor),
            imageView.topAnchor.constraint(equalTo: topAnchor),
            imageView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
    }
}
