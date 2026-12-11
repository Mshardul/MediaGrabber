import Foundation
import GrabberKit
import os

@MainActor
enum IconLibrary {
    private static var cache: [String: IconDrawing] = [:]
    static let log = Logger(subsystem: "app.mediagrabber.mac", category: "icons")

    static func drawing(_ name: DrawnIconName, theme: ThemeKind, bundle: Bundle = .main) -> IconDrawing? {
        let key = "\(theme.iconFolder)/\(name.rawValue)"
        if let cached = cache[key] {
            return cached
        }
        do {
            let drawing = try load(name, theme: theme, bundle: bundle)
            cache[key] = drawing
            return drawing
        } catch {
            log
                .error(
                    "Icon \(key, privacy: .public) could not be loaded: \(String(describing: error), privacy: .public)"
                )
            return nil
        }
    }

    private static func load(_ name: DrawnIconName, theme: ThemeKind, bundle: Bundle) throws -> IconDrawing {
        guard let url = bundle.url(
            forResource: name.rawValue,
            withExtension: "svg",
            subdirectory: "Icons/\(theme.iconFolder)"
        ) else {
            throw IconError.badFile("the file is missing from the app bundle")
        }
        return try IconFileParser.parse(Data(contentsOf: url))
    }
}
