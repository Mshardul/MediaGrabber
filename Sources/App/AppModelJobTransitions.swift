import Foundation
import GrabberKit

extension AppModel {
    func handleJobTransitions(
        _ snapshot: QueueSnapshot,
        previousStates: [UUID: JobState]
    ) {
        for job in snapshot.jobs {
            guard let previous = previousStates[job.id], previous != job.state else { continue }
            switch job.state {
            case .completed:
                handleJobCompleted(job)
            case let .failed(errorClass):
                handleJobFailed(job, errorClass: errorClass, shieldStatus: snapshot.shieldStatus)
            default:
                break
            }
        }
    }

    private func handleJobCompleted(_ job: JobSnapshot) {
        guard isAppActive() else { return }
        let title = job.title ?? job.url
        toastCenter.enqueue(ToastItem(
            text: "\(title) saved",
            actionTitle: "Reveal",
            action: { [revealSink] in
                await MainActor.run { revealSink.reveal(job.outputFiles) }
            }
        ))
    }

    private func handleJobFailed(_ job: JobSnapshot, errorClass: ErrorClass, shieldStatus: ShieldStatus) {
        guard !isAppActive() else { return }
        let title = job.title ?? job.url
        let shown = errorClass.shown(isYouTube: job.rateHost.canonical == "youtube", shieldStatus: shieldStatus)
        Task { [notificationRouter] in
            await notificationRouter.notifyJobFailed(
                title: title,
                reason: shown.presentation.sentence
            )
        }
    }
}
