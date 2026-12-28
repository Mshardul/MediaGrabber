import Foundation
import GrabberKit

private let latestReleasePage = URL(string: "https://github.com/Mshardul/MediaGrabber/releases/latest")

extension AppModel {
    func run(_ action: HealthIssue.Action, for id: HealthIssue.ID) async {
        guard !healthController.isBusy(id) else { return }
        healthController.setBusy(true, for: id)
        defer { healthController.setBusy(false, for: id) }
        switch action {
        case .checkConnection:
            if await !engine.recheckNetwork() {
                alertFailure("Still offline.")
            }
        case let .retrySite(host):
            await engine.resetCircuit(host)
        case .restartCheck:
            await restartShield()
        case .downloadAgain:
            await openLatestRelease()
        case .moveToApplications:
            await moveIntoApplications()
        case let .showFile(file):
            await show(file)
        }
    }

    func restartShield() async {
        if await !engine.restartShield() {
            alertFailure("Couldn't restart the YouTube check.")
        }
    }

    func resetAllCircuits() async {
        await engine.resetAllCircuits()
    }

    private func openLatestRelease() async {
        guard let latestReleasePage else { return }
        await openWebPage(
            latestReleasePage,
            failureText: "Couldn't open the download page.",
            failureEvent: .downloadPageOpenFailed
        )
    }

    private func show(_ file: URL) async {
        guard FileManager.default.fileExists(atPath: file.path) else {
            await log.log(.revealFileMissing(file: file.lastPathComponent))
            alertFailure(AppModelDialogs.revealMissingConfirmation().message)
            return
        }
        revealSink.reveal([file])
    }

    private func alertFailure(_ reason: String) {
        alertCenter.enqueue(AlertItem(level: .problem, text: reason))
    }
}
