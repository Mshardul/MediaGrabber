import Foundation
import Sparkle

@MainActor
final class SparkleAppUpdating: AppUpdating {
    private static let lastPromptKey = "mg.lastUpdatePrompt"

    private var controller: SPUStandardUpdaterController?
    // Sparkle holds its delegate weakly.
    private let delegate = SparkleUpdaterDelegate()
    private let defaults: UserDefaults
    private var isProbing = false
    private var isCheckQueued = false
    private var probeFoundVersion = false

    var onVersionFound: (@MainActor (String?) -> Void)?

    var onCheckFailed: (@MainActor (String) -> Void)? {
        get { delegate.onCheckFailed }
        set { delegate.onCheckFailed = newValue }
    }

    init(defaults: UserDefaults) {
        self.defaults = defaults
        delegate.onVersionFound = { [weak self] version in
            self?.probeFoundVersion = version != nil
            self?.onVersionFound?(version)
        }
        delegate.onProbeFinished = { [weak self] in self?.probeFinished() }
    }

    func start(automaticChecks: Bool) {
        guard controller == nil else {
            setAutomaticChecks(automaticChecks)
            return
        }
        let controller = SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: delegate,
            userDriverDelegate: nil
        )
        controller.updater.automaticallyDownloadsUpdates = false
        controller.updater.automaticallyChecksForUpdates = automaticChecks
        controller.startUpdater()
        self.controller = controller
    }

    func setAutomaticChecks(_ enabled: Bool) {
        controller?.updater.automaticallyChecksForUpdates = enabled
    }

    // Sparkle drops a check asked for while another runs, so one made during the probe waits.
    func checkForUpdates() {
        guard !isProbing else {
            isCheckQueued = true
            return
        }
        controller?.updater.checkForUpdates()
    }

    func checkSilently() {
        guard let updater = controller?.updater, !updater.sessionInProgress else { return }
        isProbing = true
        probeFoundVersion = false
        updater.checkForUpdateInformation()
    }

    // The probe takes the place of Sparkle's own launch check, so the window it would have shown is asked for here.
    private func probeFinished() {
        isProbing = false
        if isCheckQueued {
            isCheckQueued = false
            controller?.updater.checkForUpdates()
        } else if probeFoundVersion,
                  UpdatePromptGate.isDue(last: defaults.object(forKey: Self.lastPromptKey) as? Date, now: Date())
        {
            defaults.set(Date(), forKey: Self.lastPromptKey)
            controller?.updater.checkForUpdatesInBackground()
        }
    }
}
