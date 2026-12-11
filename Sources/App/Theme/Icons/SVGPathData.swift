import CoreGraphics
import Foundation
import SwiftUI

enum IconError: Error, Equatable {
    case badPath(String)
    case badFile(String)
}

enum SVGPathData {
    static func parse(_ data: String) throws -> Path {
        var reader = PathReader(data)
        var builder = PathBuilder()
        var command: Character?
        while true {
            reader.skipSeparators()
            if reader.atEnd {
                break
            }
            if let letter = reader.takeCommand() {
                command = letter
                if letter == "z" || letter == "Z" {
                    builder.close()
                    command = nil
                    continue
                }
            }
            guard let active = command else { throw IconError.badPath("expected a command in \(data)") }
            command = try builder.run(active, reader: &reader)
        }
        return builder.path
    }
}

private struct PathBuilder {
    var path = Path()
    private var current = CGPoint.zero
    private var start = CGPoint.zero

    mutating func close() {
        path.closeSubpath()
        current = start
    }

    mutating func run(_ command: Character, reader: inout PathReader) throws -> Character {
        let relative = command.isLowercase
        let origin = relative ? current : .zero
        switch command {
        case "M", "m":
            let point = try reader.point(from: origin)
            path.move(to: point)
            current = point
            start = point
            return relative ? "l" : "L"
        case "L", "l":
            try line(to: reader.point(from: origin))
        case "H", "h":
            try line(to: CGPoint(x: reader.number() + origin.x, y: current.y))
        case "V", "v":
            try line(to: CGPoint(x: current.x, y: reader.number() + origin.y))
        case "C", "c":
            let first = try reader.point(from: origin)
            let second = try reader.point(from: origin)
            let end = try reader.point(from: origin)
            path.addCurve(to: end, control1: first, control2: second)
            current = end
        case "A", "a":
            try arc(reader: &reader, origin: origin)
        default:
            throw IconError.badPath("unsupported command \(command)")
        }
        return command
    }

    private mutating func line(to point: CGPoint) {
        path.addLine(to: point)
        current = point
    }

    private mutating func arc(reader: inout PathReader, origin: CGPoint) throws {
        let radiusX = try abs(reader.number())
        let radiusY = try abs(reader.number())
        let rotation = try reader.number() * .pi / 180
        let large = try reader.flag()
        let sweep = try reader.flag()
        let end = try reader.point(from: origin)
        defer { current = end }
        if end == current {
            return
        }
        if radiusX == 0 || radiusY == 0 {
            path.addLine(to: end)
            return
        }
        ArcSegments(
            from: current,
            to: end,
            radii: CGSize(width: radiusX, height: radiusY),
            rotation: rotation,
            large: large,
            sweep: sweep
        ).add(to: &path)
    }
}

private struct PathReader {
    private let scalars: [Unicode.Scalar]
    private var index = 0

    init(_ text: String) {
        scalars = Array(text.unicodeScalars)
    }

    var atEnd: Bool {
        index >= scalars.count
    }

    mutating func skipSeparators() {
        while index < scalars.count, scalars[index] == "," || scalars[index].properties.isWhitespace {
            index += 1
        }
    }

    mutating func takeCommand() -> Character? {
        guard index < scalars.count, scalars[index].properties.isAlphabetic else { return nil }
        defer { index += 1 }
        return Character(scalars[index])
    }

    mutating func number() throws -> CGFloat {
        skipSeparators()
        let begin = index
        if index < scalars.count, scalars[index] == "-" || scalars[index] == "+" {
            index += 1
        }
        skipDigits()
        if index < scalars.count, scalars[index] == "." {
            index += 1
            skipDigits()
        }
        if index < scalars.count, scalars[index] == "e" || scalars[index] == "E" {
            index += 1
            if index < scalars.count, scalars[index] == "-" || scalars[index] == "+" {
                index += 1
            }
            skipDigits()
        }
        let text = String(String.UnicodeScalarView(scalars[begin ..< index]))
        guard let value = Double(text) else { throw IconError.badPath("expected a number at \(begin)") }
        return CGFloat(value)
    }

    mutating func point(from origin: CGPoint) throws -> CGPoint {
        let horizontal = try number()
        let vertical = try number()
        return CGPoint(x: origin.x + horizontal, y: origin.y + vertical)
    }

    mutating func flag() throws -> Bool {
        skipSeparators()
        guard index < scalars.count, scalars[index] == "0" || scalars[index] == "1" else {
            throw IconError.badPath("expected an arc flag at \(index)")
        }
        defer { index += 1 }
        return scalars[index] == "1"
    }

    private mutating func skipDigits() {
        while index < scalars.count, ("0" ... "9").contains(scalars[index]) {
            index += 1
        }
    }
}
