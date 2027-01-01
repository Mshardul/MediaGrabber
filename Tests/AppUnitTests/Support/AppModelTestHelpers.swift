import Foundation
@testable import GrabberKit
@testable import MediaGrabber
import TestSupport

@MainActor
enum AppModelTestHelpers {
    static func makeModel(
        defaults: UserDefaults,
        logDirectory: URL,
        engine: FakeEngine = FakeEngine(),
        envReady: Bool = true,
        debugFlags: DebugFlags = DebugFlags(),
        revealSink: FakeRevealSink = FakeRevealSink(),
        openURLSink: FakeOpenURLSink = FakeOpenURLSink(),
        persistence: FakeQueuePersisting? = nil,
        notificationRouter: (any NotificationRouting)? = nil,
        appUpdating: (any AppUpdating)? = nil,
        onboardingCompleted: Bool = true,
        bundleURL: URL = Bundle.main.bundleURL,
        locations: AppLocations = TestLocations.make(),
        pasteboard: FakePasteboard = FakePasteboard(),
        mediaOpener: (any MediaOpening)? = nil
    ) -> AppModel {
        defaults.set(onboardingCompleted, forKey: "mg.hasCompletedOnboarding")
        if let persistence {
            engine.attachPersistence(persistence)
        }
        return AppModel(
            engine: engine,
            prefs: Preferences(defaults: defaults, downloadsFolder: TestLocations.make().downloads),
            log: LogWriter(directory: logDirectory),
            locations: locations,
            defaults: defaults,
            suppression: UserDefaultsSuppressionStore(defaults: defaults),
            envProbe: FakeEnvironmentProbe(ready: envReady),
            debugFlags: debugFlags,
            notificationRouter: notificationRouter ?? FakeNotificationRouter(),
            revealSink: revealSink,
            openURLSink: openURLSink,
            mediaOpener: mediaOpener ?? FakeMediaOpening(),
            appUpdating: appUpdating ?? IdleAppUpdating(),
            bundleURL: bundleURL,
            persistence: persistence,
            pasteboard: pasteboard
        )
    }

    static func meta(title: String = "Clip", url: String = "https://x/y") -> MediaMetadata {
        MediaMetadata(title: title, durationSeconds: 10, isPlaylist: false, sourceURL: url)
    }

    static func jobSnapshot(
        id: UUID = UUID(),
        url: String = "https://example.com/v",
        outputFiles: [URL] = [],
        state: JobState = .completed,
        playlistGroupID: UUID? = nil,
        kind: DownloadKind = .video(maxHeight: 1080)
    ) -> JobSnapshot {
        JobSnapshot(
            id: id,
            url: url,
            rateHost: RateHost(urlString: url),
            title: "Clip",
            state: state,
            progress: nil,
            kind: kind,
            durationSeconds: 10,
            extractor: "youtube",
            addedAt: Date(),
            finishedAt: Date(),
            destFolder: URL(fileURLWithPath: "/tmp"),
            outputFiles: outputFiles,
            sizeBytes: 100,
            actualQuality: "1080p",
            attempt: 1,
            cooldownUntil: nil,
            playerClientUsed: nil,
            playlistGroupID: playlistGroupID,
            integrityVerdict: .passed,
            availableActions: [.reveal]
        )
    }

    static func logContainsEvent(_ event: String, in directory: URL) throws -> Bool {
        let logFile = directory.appendingPathComponent("app.log")
        guard FileManager.default.fileExists(atPath: logFile.path) else { return false }
        let text = try String(contentsOf: logFile, encoding: .utf8)
        return text.contains("\"event\":\"\(event)\"")
    }
}

@MainActor
final class FakeNotificationRouter: NotificationRouting {
    private(set) var notifiedFailures: [(title: String, reason: String)] = []

    private(set) var choiceNotifications = 0

    func notifyJobFailed(title: String, reason: String) async {
        notifiedFailures.append((title, reason))
    }

    func notifyChoiceNeeded() async {
        choiceNotifications += 1
    }
}
