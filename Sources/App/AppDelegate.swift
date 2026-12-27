import AppKit
import GrabberKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    var quitCoordinator: QuitCoordinator?
    private(set) var incomingLinks: IncomingLinkController?

    private enum IncomingLink {
        case url(URL)
        case text(String)
    }

    private var heldLinks: [IncomingLink] = []
    private var clipboardPollTimer: Timer?

    // Links can arrive before the window has loaded the list; they wait here until it has.
    func attach(_ controller: IncomingLinkController) async {
        incomingLinks = controller
        let waiting = heldLinks
        heldLinks = []
        for link in waiting {
            await deliver(link, to: controller)
        }
    }

    func open(_ url: URL) {
        receive(.url(url))
    }

    private func receive(_ link: IncomingLink) {
        guard let incomingLinks else {
            heldLinks.append(link)
            return
        }
        Task { await deliver(link, to: incomingLinks) }
    }

    private func deliver(_ link: IncomingLink, to controller: IncomingLinkController) async {
        switch link {
        case let .url(url): await controller.handleOpenURL(url)
        case let .text(text): await controller.handlePlainText(text)
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let quitCoordinator else {
            return .terminateNow
        }
        Task {
            let shouldQuit = await quitCoordinator.requestTerminate()
            sender.reply(toApplicationShouldTerminate: shouldQuit)
        }
        return .terminateLater
    }

    func applicationDidFinishLaunching(_: Notification) {
        // Screenshot and test runs take no links from outside: no Services entry and no clipboard checks.
        guard !RunMode.isIsolatedRun else { return }
        NSApp.servicesProvider = self
    }

    func applicationDidBecomeActive(_: Notification) {
        guard !RunMode.isIsolatedRun else { return }
        Task { await incomingLinks?.applicationDidBecomeActive() }
        startClipboardPolling()
    }

    func applicationDidResignActive(_: Notification) {
        stopClipboardPolling()
    }

    func application(_: NSApplication, open urls: [URL]) {
        NSApp.activate(ignoringOtherApps: true)
        urls.forEach(open)
    }

    @objc
    func downloadWithMediaGrabber(
        _ pboard: NSPasteboard,
        userData _: String?,
        error _: AutoreleasingUnsafeMutablePointer<NSString?>
    ) {
        guard let text = pboard.string(forType: .string) ?? pboard.string(forType: .URL) else {
            return
        }
        NSApp.activate(ignoringOtherApps: true)
        receive(.text(text))
    }

    private func startClipboardPolling() {
        guard clipboardPollTimer == nil else { return }
        let timer = Timer.scheduledTimer(
            withTimeInterval: IncomingLinkController.pollInterval,
            repeats: true
        ) { [weak self] _ in
            Task { @MainActor in await self?.incomingLinks?.pollPasteboard() }
        }
        clipboardPollTimer = timer
    }

    private func stopClipboardPolling() {
        clipboardPollTimer?.invalidate()
        clipboardPollTimer = nil
    }
}
