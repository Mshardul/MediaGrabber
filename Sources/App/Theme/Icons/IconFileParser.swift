import Foundation
import SwiftUI

final class IconFileParser: NSObject, XMLParserDelegate {
    private var layers: [IconLayer] = []
    private var failure: IconError?
    private var sawRoot = false

    static func parse(_ data: Data) throws -> IconDrawing {
        let reader = IconFileParser()
        let xml = XMLParser(data: data)
        xml.delegate = reader
        guard xml.parse() else {
            throw reader.failure ?? IconError.badFile(xml.parserError?.localizedDescription ?? "unreadable")
        }
        if let failure = reader.failure {
            throw failure
        }
        guard !reader.layers.isEmpty else { throw IconError.badFile("no shapes") }
        return IconDrawing(layers: reader.layers)
    }

    func parser(
        _ parser: XMLParser,
        didStartElement name: String,
        namespaceURI _: String?,
        qualifiedName _: String?,
        attributes: [String: String]
    ) {
        guard failure == nil else { return }
        do {
            if !sawRoot {
                try readRoot(name, attributes)
            } else {
                try readPath(name, attributes)
            }
        } catch let error as IconError {
            failure = error
            parser.abortParsing()
        } catch {
            failure = .badFile(error.localizedDescription)
            parser.abortParsing()
        }
    }

    private func readRoot(_ name: String, _ attributes: [String: String]) throws {
        guard name == "svg", attributes["viewBox"] == "0 0 \(Int(IconDrawing.grid)) \(Int(IconDrawing.grid))" else {
            throw IconError.badFile("the root must be an svg with a 24 by 24 viewBox")
        }
        sawRoot = true
    }

    private func readPath(_ name: String, _ attributes: [String: String]) throws {
        guard name == "path", let data = attributes["d"], let classes = attributes["class"] else {
            throw IconError.badFile("only path elements with class and d are allowed, found \(name)")
        }
        try layers.append(IconLayer(path: SVGPathData.parse(data), style: IconLayerStyle(classes: classes)))
    }
}
