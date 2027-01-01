import Foundation
import GrabberKit

extension AppModel {
    func handleJobTransitions(
        _ snapshot: QueueSnapshot,
        previousStates: [UUID: JobState],
        previousGroups: [PlaylistGroupSnapshot]
    ) {
        for job in snapshot.jobs {
            guard let previous = previousStates[job.id], previous != job.state else { continue }
            switch job.state {
            case .completed where job.playlistGroupID == nil:
                handleJobCompleted(job)
            case let .failed(errorClass):
                handleJobFailed(job, errorClass: errorClass, shieldStatus: snapshot.shieldStatus)
            case .awaitingNameChoice where !isAppActive():
                Task { [notificationRouter] in await notificationRouter.notifyChoiceNeeded() }
            default:
                break
            }
        }
        updateNameClash(snapshot.jobs)
        let finished = PlaylistSavedSummary.finished(
            previous: previousGroups,
            current: snapshot.playlistGroups,
            waiting: Set(snapshot.jobs.filter { $0.state == .awaitingNameChoice }.compactMap(\.playlistGroupID)),
            wasWaiting: Set(snapshot.jobs.filter { previousStates[$0.id] == .awaitingNameChoice }
                .compactMap(\.playlistGroupID))
        )
        for group in finished {
            handlePlaylistSaved(group, jobs: snapshot.jobs.filter { $0.playlistGroupID == group.id })
        }
    }

    private func handleJobCompleted(_ job: JobSnapshot) {
        raiseSaved("\(job.title ?? job.url) saved", files: job.outputFiles, jobID: job.id)
    }

    private func handlePlaylistSaved(_ group: PlaylistGroupSnapshot, jobs: [JobSnapshot]) {
        guard let first = jobs.first else { return }
        let count = group.completedCount == 1 ? "1 video" : "\(group.completedCount) videos"
        raiseSaved("\(group.title): \(count) saved", files: jobs.flatMap(\.outputFiles), jobID: first.id)
    }

    private func raiseSaved(_ text: String, files: [URL], jobID: UUID) {
        guard isAppActive() else { return }
        alertCenter.enqueue(AlertItem(
            level: .healthy,
            text: text,
            actionTitle: "Reveal",
            action: { [weak self] in await self?.reveal(files, jobID: jobID) }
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
