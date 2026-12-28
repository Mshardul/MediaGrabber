import Foundation
import GrabberKit

extension AppModel {
    func openFinishedRow(_ id: UUID) async {
        guard prefs.opensOnDoubleClick,
              let snapshot = rowStore.rows.first(where: { $0.id == id })?.snapshot,
              snapshot.state == .completed
        else { return }
        guard let file = snapshot.outputFiles.first(where: { FileManager.default.fileExists(atPath: $0.path) })
        else {
            await log.log(.revealTargetMissing(jobID: id))
            _ = await confirm(AppModelDialogs.revealMissingConfirmation())
            return
        }
        let chosen = if case .audio = snapshot.kind {
            prefs.audioPlayerID
        } else {
            prefs.videoPlayerID
        }
        let application = chosen.flatMap { mediaOpener.applicationURL(bundleID: $0) }
        do {
            try await mediaOpener.open(file, with: application)
        } catch {
            await log.log(.fileOpenFailed(jobID: id, error: error.localizedDescription))
            alertCenter.enqueue(AlertItem(level: .warning, text: "Couldn't open that file."))
            return
        }
        if chosen != nil, application == nil {
            alertCenter.enqueue(AlertItem(
                level: .warning,
                text: "The chosen player is gone, so the file opened in the default app."
            ))
        }
    }
}
