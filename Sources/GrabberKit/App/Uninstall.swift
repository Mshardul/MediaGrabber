import Foundation

public enum UninstallResult: Equatable, Sendable {
    case removed
    case needsManualRemoval
    case failed
}

public enum UninstallCopy {
    public static let confirmTitle = "Uninstall MediaGrabber?"
    public static let confirmButton = "Uninstall"
    public static let manualTitle = "One step left"
    public static let manualMessage = "App data is gone. Move the app to the Trash."
    public static let failedTitle = "Couldn't remove MediaGrabber"
    public static let failedMessage = "Its data couldn't be deleted, so it's still installed."

    public static func message(unfinishedCount: Int) -> String {
        let base = "App data is deleted; downloads stay."
        guard unfinishedCount > 0 else { return base }
        let stopping = unfinishedCount == 1 ? "download stops" : "downloads stop"
        return base + " \(unfinishedCount) unfinished \(stopping)."
    }

    public static func unfinishedCount(_ states: [JobState]) -> Int {
        states.count(where: isUnfinished)
    }

    private static func isUnfinished(_ state: JobState) -> Bool {
        switch state {
        case .completed, .cancelled, .failed:
            false
        case .queued, .probing, .running, .paused, .waitingForNetwork, .cooldown:
            true
        }
    }
}

public protocol UninstallEffects: Sendable {
    func shutdown() async
    func stopSaving()
    func deleteFootprint() throws
    func clearPreferences()
    func trashBundle() throws
}

public enum UninstallSequence {
    public static func run(_ effects: any UninstallEffects) async -> UninstallResult {
        await effects.shutdown()
        effects.stopSaving()
        do {
            try effects.deleteFootprint()
        } catch {
            return .failed
        }
        effects.clearPreferences()
        do {
            try effects.trashBundle()
        } catch {
            return .needsManualRemoval
        }
        return .removed
    }
}
