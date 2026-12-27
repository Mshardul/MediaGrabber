import Foundation

public enum LinkExtractor {
    public static func extract(from raw: String) -> URL? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("<"), text.hasSuffix(">"), text.count >= 2 {
            text = String(text.dropFirst().dropLast())
        }

        guard let range = firstHTTPURLRange(in: text) else {
            return nil
        }

        return url(from: text[range])
    }

    public static func extractWholeString(from raw: String) -> URL? {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("<"), text.hasSuffix(">"), text.count >= 2 {
            text = String(text.dropFirst().dropLast())
        }

        guard let range = firstHTTPURLRange(in: text),
              range.lowerBound == text.startIndex,
              range.upperBound == text.endIndex
        else {
            return nil
        }

        return url(from: text[range])
    }

    public static func isWebLink(_ url: URL) -> Bool {
        ["http", "https"].contains(url.scheme?.lowercased())
    }

    // Sentence punctuation after a link is not part of it; a bracket is kept when the link opened it.
    private static func url(from candidate: Substring) -> URL? {
        var link = candidate
        while let last = link.last, punctuation.contains(last) || isUnopened(last, in: link) {
            link = link.dropLast()
        }
        return URL(string: String(link))
    }

    private static func isUnopened(_ character: Character, in link: Substring) -> Bool {
        guard let opening = brackets[character] else { return false }
        return link.count { $0 == character } > link.count { $0 == opening }
    }

    private static func firstHTTPURLRange(in text: String) -> Range<String.Index>? {
        let schemes = ["https://", "http://"]
        var earliest: Range<String.Index>?

        for scheme in schemes {
            var searchStart = text.startIndex
            while searchStart < text.endIndex {
                guard let found = text.range(
                    of: scheme, options: .caseInsensitive, range: searchStart ..< text.endIndex
                ) else {
                    break
                }
                let urlEnd = endOfURL(in: text, startingAt: found.lowerBound)
                let range = found.lowerBound ..< urlEnd
                if earliest == nil || range.lowerBound < earliest!.lowerBound {
                    earliest = range
                }
                searchStart = found.upperBound
            }
        }

        return earliest
    }

    private static func endOfURL(in text: String, startingAt start: String.Index) -> String.Index {
        var index = start
        while index < text.endIndex, !text[index].isWhitespace, !terminators.contains(text[index]) {
            index = text.index(after: index)
        }
        return index
    }

    // Angle brackets wrap URLs in mail clients and Markdown; a bare URL never contains them.
    private static let terminators: Set<Character> = ["<", ">"]
    private static let punctuation: Set<Character> = [".", ",", ";", ":", "!", "?", "'", "\"", "’", "”"]
    private static let brackets: [Character: Character] = [")": "(", "]": "[", "}": "{"]
}
