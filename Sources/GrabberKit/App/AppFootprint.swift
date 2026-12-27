import Foundation
import os

public enum AppFootprint {
    public static func remove(in locations: AppLocations, fileManager: FileManager = .default) throws {
        for url in locations.footprintDirectories where fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
        removeExtensionContainer(locations.extensionContainer, fileManager: fileManager)
        let preferences = locations.preferenceFile
        if fileManager.fileExists(atPath: preferences.path) {
            try fileManager.removeItem(at: preferences)
        }
    }

    // macOS guards the container itself, so a refusal is logged and does not stop the uninstall.
    private static func removeExtensionContainer(_ container: URL, fileManager: FileManager) {
        guard fileManager.fileExists(atPath: container.path) else { return }
        for url in [container, container.appendingPathComponent("Data", isDirectory: true)] {
            do {
                try fileManager.removeItem(at: url)
                return
            } catch {
                Logger(subsystem: AppLocations.preferenceDomain, category: "uninstall")
                    .error("Couldn't remove \(url.lastPathComponent, privacy: .public): \(error)")
            }
        }
    }
}
