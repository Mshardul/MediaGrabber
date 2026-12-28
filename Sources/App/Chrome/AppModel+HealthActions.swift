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
        guard let latestReleasePage, openURLSink.open(latestReleasePage) else {
            await log.log(.downloadPageOpenFailed)
            offerReleaseLink()
            return
        }
    }

    // Stays on screen, or the button would be gone before it could be used.
    private func offerReleaseLink() {
        alertCenter.enqueue(AlertItem(
            level: .problem,
            text: "Couldn't open the download page.",
            actionTitle: "Copy link",
            action: { [weak self] in await self?.copyReleaseLink() },
            staysUntilClosed: true
        ))
    }

    private func copyReleaseLink() {
        guard let link = latestReleasePage?.absoluteString else { return }
        pasteboard.writeString(link)
        // Without this the app would offer to download its own release page.
        incomingLinkController?.markAppPasteboardWrite(link)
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
