import Foundation
import GrabberKit

extension AppModel {
    func makeSignInTestProbe() -> (any MetadataProbing)? {
        guard let path = latestEnvironmentReport?.ytDlp?.path else { return nil }
        return makeCanaryProbe(path)
    }

    func restartShield() async {
        let succeeded = await engine.restartShield()
        if !succeeded {
            toastCenter.enqueue(ToastItem(
                text: "Couldn't restart the YouTube check.",
                actionTitle: nil,
                action: nil
            ))
        }
    }

    func cancelJob() async {
        guard let id = lastSubmittedJobID else { return }
        await engine.cancel(id)
    }

    func resetCircuit(host: RateHost) async {
        await engine.resetCircuit(host)
    }

    func resetAllCircuits() async {
        await engine.resetAllCircuits()
    }

    func resetAllSettings() {
        prefs.resetToDefaults()
        suppression.reset()
        appUpdating.setAutomaticChecks(prefs.autoCheckAppUpdates)
    }
}
