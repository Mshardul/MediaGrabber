import Foundation
import GrabberKit

extension AppModel {
    func makeSignInTestProbe() -> (any MetadataProbing)? {
        guard let path = latestEnvironmentReport?.ytDlp?.path else { return nil }
        return makeCanaryProbe(path)
    }

    func reportShareFailure(_ error: any Error) async {
        await log.log(.diagnosticsShareFailed(error: error.localizedDescription), level: .error)
        _ = await confirm(AppModelDialogs.shareFailedNotice())
    }

    func cancelJob() async {
        guard let id = lastSubmittedJobID else { return }
        await engine.cancel(id)
    }

    func resetAllSettings() async {
        prefs.resetToDefaults()
        suppression.reset()
        appUpdating.setAutomaticChecks(prefs.autoCheckAppUpdates)
        await applyDownloadLimit()
    }
}
