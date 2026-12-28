import AppKit
import GrabberKit

enum ColumnMetrics {
    private static let widths: [ColumnID: CGFloat] = [
        .title: 100, .thumbnail: 0, .status: 150, .remark: 160, .progress: 64,
        .speed: 56, .eta: 64, .type: 56, .quality: 72,
        .size: 56, .duration: 80, .site: 96,
        .addedAt: 120, .finishedAt: 120, .destination: 120,
        .attempt: 64, .clientUsed: 64, .actions: 159
    ]

    private static let titles: [ColumnID: String] = [
        .title: "Title", .thumbnail: "Thumbnail", .status: "Status", .remark: "Remark",
        .progress: "Progress", .speed: "Speed", .eta: "ETA", .type: "Type", .quality: "Quality",
        .size: "Size", .site: "Site", .addedAt: "Added at",
        .finishedAt: "Finished at", .duration: "Duration",
        .destination: "Destination", .attempt: "Attempt",
        .clientUsed: "Client used", .actions: "Actions"
    ]

    private static let filterable: Set<ColumnID> = [
        .title, .status, .type, .quality, .site, .destination, .clientUsed
    ]

    static let homeRailWidth: CGFloat = 160

    static func tableViewport(windowWidth: CGFloat) -> CGFloat {
        windowWidth - homeRailWidth - 1
    }

    static func width(for column: ColumnID) -> CGFloat {
        widths[column] ?? 80
    }

    // Wide enough for the whole heading with its icons, used when the window has the room.
    static func roomyWidth(for column: ColumnID, headerFont: NSFont) -> CGFloat {
        let text = title(for: column).uppercased() as NSString
        let heading = text.size(withAttributes: GridHeaderCell.titleAttributes(font: headerFont)).width
        let icons = (supportsSort(column) ? 1 : 0) + (supportsFilter(column) ? 1 : 0)
        let header = ceil(heading) + GridHeaderCell.padding + GridHeaderCell.iconWidth * CGFloat(icons)
        // A speed such as "11.4 MB/s" is longer than its heading.
        return max(width(for: column), header, column == .speed ? 80 : 0)
    }

    static func resolvedWidth(for column: ColumnID, config: ColumnConfig) -> CGFloat {
        if let override = config.columnWidths[column] {
            return clamped(CGFloat(override), for: column)
        }
        return width(for: column)
    }

    static func minWidth(for column: ColumnID) -> CGFloat {
        switch column {
        case .title: 80
        case .speed: 56
        case .eta: 64
        case .attempt: 48
        case .type: 56
        case .quality: 72
        case .progress: 64
        case .size: 56
        case .actions: width(for: .actions)
        default: 64
        }
    }

    static func clamped(_ width: CGFloat, for column: ColumnID) -> CGFloat {
        max(minWidth(for: column), width)
    }

    static func isResizable(_ column: ColumnID) -> Bool {
        column != .actions && column != .thumbnail
    }

    // One-shot measure for double-click divider autofit; padding covers cell insets.
    static func cellChrome(for column: ColumnID, showsThumbnail: Bool) -> CGFloat {
        switch column {
        case .title: showsThumbnail ? 92 : 34
        case .status: 42
        default: 16
        }
    }

    static func autoFitWidth(
        sampleStrings: [String], min minWidth: CGFloat, font: NSFont, chrome: CGFloat = 16
    ) -> CGFloat {
        let attributes: [NSAttributedString.Key: Any] = [.font: font]
        let widest = sampleStrings
            .map { ($0 as NSString).size(withAttributes: attributes).width }
            .max() ?? 0
        return max(minWidth, ceil(widest) + chrome)
    }

    static func totalWidth(for columns: [ColumnID], config: ColumnConfig) -> CGFloat {
        columns.reduce(0) { $0 + resolvedWidth(for: $1, config: config) + Spacing.s4 }
    }

    static func title(for column: ColumnID) -> String {
        titles[column] ?? column.rawValue
    }

    static func supportsFilter(_ column: ColumnID) -> Bool {
        filterable.contains(column)
    }

    static func supportsSort(_ column: ColumnID) -> Bool {
        column != .actions && column != .thumbnail
    }
}
