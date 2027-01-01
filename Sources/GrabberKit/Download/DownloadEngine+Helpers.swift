import Foundation

extension DownloadEngine {
    public static func availableActions(
        for state: JobState,
        isImmediatelySchedulable: Bool = false,
        signInAdvice: SignInAdvice = .none,
        offerSiteSignIn: Bool = false
    ) -> Set<RowAction> {
        switch state {
        case .queued:
            isImmediatelySchedulable
                ? [.cancel, .remove, .openInBrowser]
                : [.cancel, .forceStart, .remove, .openInBrowser]
        case .probing:
            [.cancel, .remove, .openInBrowser]
        case .running:
            [.pause, .cancel, .remove, .openInBrowser, .showLog]
        case .paused:
            [.resume, .cancel, .remove, .openInBrowser, .showLog]
        case .waitingForNetwork:
            [.cancel, .remove, .openInBrowser, .showLog]
        case .cooldown:
            [.forceStart, .cancel, .remove, .openInBrowser, .showLog]
        case .awaitingNameChoice:
            [.chooseName, .remove, .openInBrowser, .showLog]
        case .completed:
            [.reveal, .remove, .openInBrowser, .showLog]
        case .cancelled:
            [.retry, .remove, .openInBrowser, .showLog]
        case let .failed(errorClass):
            errorClass.presentation.offeredActions
                .union(signInAdvice == .suggest || offerSiteSignIn ? [.retryWithCookies] : [])
                .union([.remove, .openInBrowser, .showLog])
        }
    }

    static func errorClass(for error: MetadataError) -> ErrorClass {
        if let matching = error.matchingErrorClass {
            return matching
        }
        return switch error {
        case .network:
            .networkDown
        case .ytDlpMissing, .launchFailed:
            .depMissing
        case let .unknown(raw):
            .unknown(raw: raw)
        case .hostBlocked:
            .rateLimited()
        default:
            .unknown(raw: "\(error)")
        }
    }

    static func resolvedExitClass(
        kind: DownloadKind,
        lastError: ErrorClass?,
        sawAudioOnly: Bool,
        exitCode: Int? = nil
    ) -> ErrorClass {
        if case .sabrGated = lastError {
            return .sabrGated
        }
        if sawAudioOnly, isVideoKind(kind), isReplaceable(lastError) {
            return .formatsMissing
        }
        if let lastError {
            return lastError
        }
        if let exitCode {
            return .unknown(raw: "yt-dlp exited \(exitCode)")
        }
        return .unknown(raw: "yt-dlp exited")
    }

    private static func isVideoKind(_ kind: DownloadKind) -> Bool {
        if case .video = kind {
            return true
        }
        return false
    }

    private static func isReplaceable(_ lastError: ErrorClass?) -> Bool {
        guard let lastError else { return true }
        if case .unknown = lastError {
            return true
        }
        return false
    }

    func publishRestoredJobs() -> Bool {
        for job in jobs where job.state == .completed {
            job.progress = Self.completedProgress(for: job)
        }
        let hasJobs = !jobs.isEmpty
        if hasJobs {
            bump()
            emitSnapshot()
        }
        evaluateSchedule()
        return hasJobs
    }

    static func completedProgress(for job: DownloadJob) -> Progress {
        Progress(
            fraction: 1,
            downloadedBytes: job.sizeBytes ?? job.progress?.downloadedBytes ?? 0,
            totalBytes: job.sizeBytes ?? job.progress?.totalBytes
        )
    }
}
