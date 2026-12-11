import CoreGraphics
import SwiftUI

enum IconTone: Equatable {
    case primary
    case secondary
    case paper
}

struct IconPaint: Equatable {
    let tone: IconTone
    var opacity: Double = 1
}

struct IconLayerStyle: Equatable {
    private enum Part {
        case line(IconTone)
        case tintedLine(IconTone)
        case solid(IconTone)
        case print(IconTone, width: CGFloat)
        case bold
        case evenOdd
    }

    private static let tint = 0.18
    private static let lineWidth: CGFloat = 1.75
    private static let boldWidth: CGFloat = 2.2
    private static let printedWidth: CGFloat = 3
    private static let paperWidth: CGFloat = 2.4

    private static let parts: [String: Part] = [
        "au-line": .line(.primary),
        "au-fill": .tintedLine(.primary),
        "au-fill-b": .tintedLine(.secondary),
        "au-detail": .line(.secondary),
        "au-dot": .solid(.primary),
        "au-dot-b": .solid(.secondary),
        "au-bold": .bold,
        "td-a": .solid(.primary),
        "td-b": .solid(.secondary),
        "td-p": .solid(.paper),
        "td-sa": .print(.primary, width: printedWidth),
        "td-sb": .print(.secondary, width: printedWidth),
        "td-sp": .print(.paper, width: paperWidth),
        "td-eo": .evenOdd
    ]

    private(set) var fill: IconPaint?
    private(set) var stroke: IconPaint?
    private(set) var strokeWidth: CGFloat = 0
    private(set) var evenOdd = false

    init(classes: String) throws {
        var bold = false
        for name in classes.split(whereSeparator: \.isWhitespace) {
            guard let part = Self.parts[String(name)] else { throw IconError.badFile("unknown class \(name)") }
            switch part {
            case let .line(tone): addLine(tone)
            case let .tintedLine(tone):
                addLine(tone)
                fill = IconPaint(tone: tone, opacity: Self.tint)
            case let .solid(tone): fill = IconPaint(tone: tone)
            case let .print(tone, width):
                stroke = IconPaint(tone: tone)
                strokeWidth = width
            case .bold: bold = true
            case .evenOdd: evenOdd = true
            }
        }
        guard fill != nil || stroke != nil else { throw IconError.badFile("class \(classes) draws nothing") }
        if bold, stroke != nil {
            strokeWidth = Self.boldWidth
        }
    }

    private mutating func addLine(_ tone: IconTone) {
        stroke = IconPaint(tone: tone)
        strokeWidth = Self.lineWidth
    }
}
