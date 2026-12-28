import Foundation
import GrabberKit

extension AppModel {
    func openProjectPage(_ url: URL) {
        Task {
            await openWebPage(url, failureText: "Couldn't open that page.", failureEvent: .webPageOpenFailed)
        }
    }

    func openWebPage(_ url: URL, failureText: String, failureEvent: LogEvent) async {
        guard !openURLSink.open(url) else { return }
        await log.log(failureEvent)
        // Stays on screen, or the button would be gone before it could be used.
        alertCenter.enqueue(AlertItem(
            level: .problem,
            text: failureText,
            actionTitle: "Copy link",
            action: { [weak self] in await self?.copyLink(url) },
            staysUntilClosed: true
        ))
    }

    private func copyLink(_ url: URL) {
        let link = url.absoluteString
        pasteboard.writeString(link)
        // Without this the app would offer to download its own page.
        incomingLinkController?.markAppPasteboardWrite(link)
    }
}
