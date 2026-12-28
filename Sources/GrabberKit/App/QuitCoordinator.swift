import Foundation

public final class QuitCoordinator: Sendable {
    private let engine: any DownloadEngineProtocol
    private let persistence: any QueuePersisting
    private let confirmer: any Confirming
    // Uninstall deletes the footprint itself. A later quit must not write it back.
    private let abandonSaves = Locked(false)
    private let agreed = Locked(false)

    public init(
        engine: any DownloadEngineProtocol,
        persistence: any QueuePersisting,
        confirmer: any Confirming
    ) {
        self.engine = engine
        self.persistence = persistence
        self.confirmer = confirmer
    }

    public func abandonWithoutSaving() {
        abandonSaves.mutate { $0 = true }
    }

    // For a change that must not be undone by a later Cancel: ask first, then quit without asking again.
    public func agreeToQuit() async -> Bool {
        guard await confirmQuit() else { return false }
        agreed.mutate { $0 = true }
        return true
    }

    public func withdrawAgreement() {
        agreed.mutate { $0 = false }
    }

    public func requestTerminate() async -> Bool {
        if abandonSaves.read({ $0 }) {
            await engine.shutdown()
            return true
        }
        if agreed.read({ $0 }) {
            // A failed save is logged by the store, and the answer was already given.
            _ = await persistence.flushNow()
        } else {
            guard await confirmQuit() else { return false }
        }
        await engine.shutdown()
        return true
    }

    private func confirmQuit() async -> Bool {
        let snapshot = await engine.currentSnapshot()
        let hasActive = await engine.hasActiveJobs()
        if hasActive || snapshot.queueHalt != nil {
            let confirmed = await confirmer.confirm(Self.quitConfirmation())
            if !confirmed {
                return false
            }
        }

        let failures = await persistence.flushNow()
        if !failures.isEmpty {
            guard await confirmer.confirm(Self.saveFailedConfirmation(failures)) else { return false }
        }
        return true
    }

    public static func quitConfirmation() -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Quit MediaGrabber?",
            message: "Unfinished downloads stay in your list for next time.",
            confirmTitle: "Quit anyway",
            cancelTitle: "Cancel",
            isDestructive: true
        )
    }

    public static func saveFailedConfirmation(_ failures: [String]) -> ConfirmationRequest {
        ConfirmationRequest(
            title: "Couldn't save before quitting",
            message: "Quitting now loses your latest changes.",
            confirmTitle: "Quit anyway",
            cancelTitle: "Cancel",
            kind: .warning,
            details: failures.joined(separator: " ")
        )
    }
}
