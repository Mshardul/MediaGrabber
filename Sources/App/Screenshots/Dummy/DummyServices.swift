#if DEBUG
    import Foundation
    import GrabberKit
    import os

    struct DummyEnvironmentProbe: EnvironmentProbing {
        let world: DummyWorld

        func probe() async -> EnvironmentReport {
            world.environment
        }
    }

    // Serves both checks: only the sign-in test sends a browser's cookies.
    struct DummyMetadataProbe: MetadataProbing {
        let world: DummyWorld

        func probe(
            _: String,
            context: ExtractorContext,
            onWait _: (@Sendable (Date?) -> Void)?
        ) async -> Result<MediaMetadata, MetadataError> {
            guard context.cookieArgument == nil else { return world.signInResult }
            return world.testRunPasses ? .success(DummyWorld.testRunMetadata) : .failure(.unavailable)
        }

        func probePlaylist(
            _: String,
            context _: ExtractorContext,
            onWait _: (@Sendable (Date?) -> Void)?
        ) async -> Result<PlaylistDump, MetadataError> {
            .failure(.unsupported)
        }
    }

    struct DummyNotificationRouter: NotificationRouting {
        func notifyJobFailed(title _: String, reason _: String) async {}
        func notifyChoiceNeeded() async {}
    }

    struct DummyRevealSink: RevealSink {
        func reveal(_: [URL]) {}
    }

    struct DummyOpenURLSink: OpenURLSink {
        func open(_: URL) -> Bool {
            true
        }
    }

    struct DummySettingsLink: SettingsLinkOpening {
        func open(_: URL) {}
    }

    struct DummySharePresenter: SharePresenting {
        func share(data _: Data, filename _: String, onFailure _: @MainActor (any Error) -> Void) {}
    }

    struct DummyMediaOpener: MediaOpening {
        func players(for _: MediaType) -> [PlayerApp] {
            [PlayerApp(bundleID: "com.example.player", name: "Example Player")]
        }

        func applicationURL(bundleID _: String) -> URL? {
            nil
        }

        func open(_: URL, with _: URL?) async throws {}
    }

    // Stands where the real clipboard would, so a run never reads what the developer copied.
    final class DummyPasteboard: PasteboardReading, PasteboardWriting {
        private let reads = OSAllocatedUnfairLock(initialState: 0)

        var readCount: Int {
            reads.withLock { $0 }
        }

        var changeCount: Int {
            0
        }

        func readString() -> String? {
            reads.withLock { $0 += 1 }
            return nil
        }

        func writeString(_: String) {}
    }
#endif
