import GrabberKit

extension MediaGrabberApp {
    static func showSaveFailures(of persistence: Persistence, in model: AppModel) {
        persistence.reportSaveFailure { [weak model] sentence in
            Task { @MainActor in
                model?.alertCenter.enqueue(AlertItem(level: .problem, text: sentence, staysUntilClosed: true))
            }
        }
    }

    static func showLoadFailures(of persistence: Persistence, in model: AppModel) {
        persistence.reportLoadFailure { [weak model] notice in
            Task { @MainActor in
                guard let model else { return }
                model.alertCenter.enqueue(AlertItem(
                    level: .problem,
                    text: notice.sentence,
                    actionTitle: notice.actionTitle,
                    action: { [revealSink = model.revealSink] in
                        await MainActor.run { revealSink.reveal([notice.fileURL]) }
                    },
                    staysUntilClosed: true
                ))
                if !notice.copied {
                    model.healthController.listCannotBeSaved(file: notice.fileURL, now: .now)
                }
            }
        }
    }
}
