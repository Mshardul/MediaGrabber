import Sparkle

@MainActor
final class SparkleUpdaterDelegate: NSObject, SPUUpdaterDelegate {
    var onVersionFound: (@MainActor (String?) -> Void)?
    var onCheckFailed: (@MainActor (String) -> Void)?
    var onProbeFinished: (@MainActor () -> Void)?

    // Sparkle calls its delegate on the main thread.
    nonisolated func updater(_: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        let version = item.displayVersionString
        MainActor.assumeIsolated { onVersionFound?(version) }
    }

    nonisolated func updaterDidNotFindUpdate(_: SPUUpdater) {
        MainActor.assumeIsolated { onVersionFound?(nil) }
    }

    nonisolated func updater(
        _: SPUUpdater,
        didFinishUpdateCycleFor check: SPUUpdateCheck,
        error _: (any Error)?
    ) {
        guard check == .updateInformation else { return }
        MainActor.assumeIsolated { onProbeFinished?() }
    }

    nonisolated func updater(_: SPUUpdater, didAbortWithError error: any Error) {
        // Finding nothing newer arrives here too, and is not a failure.
        guard (error as NSError).code != Int(SUError.noUpdateError.rawValue) else { return }
        let reason = error.localizedDescription
        MainActor.assumeIsolated { onCheckFailed?(reason) }
    }
}
