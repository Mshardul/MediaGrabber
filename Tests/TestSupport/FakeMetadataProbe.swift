import Foundation
@testable import GrabberKit

public final class FakeMetadataProbe: MetadataProbing, @unchecked Sendable {
    public typealias Outcome = Result<MediaMetadata, MetadataError>
    public typealias PlaylistOutcome = Result<PlaylistDump, MetadataError>

    private struct State {
        var fallback: Outcome
        var playlistFallback: PlaylistOutcome = .failure(.malformedOutput)
        var queued: [Outcome] = []
        var playlistQueued: [PlaylistOutcome] = []
        var probedURLs: [String] = []
        var probedContexts: [ExtractorContext] = []
        var playlistContexts: [ExtractorContext] = []
        var perProbeDelay: Duration = .zero
    }

    private let box: LockedBox<State>

    public init(default fallback: Outcome = .failure(.malformedOutput)) {
        box = LockedBox(State(fallback: fallback))
    }

    public var probedURLs: [String] {
        box.read { $0.probedURLs }
    }

    public var probedContexts: [ExtractorContext] {
        box.read { $0.probedContexts }
    }

    public var playlistContexts: [ExtractorContext] {
        box.read { $0.playlistContexts }
    }

    public var perProbeDelay: Duration {
        get { box.read { $0.perProbeDelay } }
        set { box.mutate { $0.perProbeDelay = newValue } }
    }

    public func result(_ result: Outcome) {
        box.mutate { $0.fallback = result }
    }

    public func results(_ outcomes: [Outcome]) {
        box.mutate { $0.queued = outcomes }
    }

    public func playlistResults(_ outcomes: [PlaylistOutcome]) {
        box.mutate { $0.playlistQueued = outcomes }
    }

    public func playlistResult(_ result: PlaylistOutcome) {
        box.mutate { $0.playlistFallback = result }
    }

    // Defaults are probe-complete so the job downloads after probing.
    public static func success(
        title: String,
        durationSeconds: Int? = 10,
        extractor: String? = "youtube",
        sourceURL: String = "",
        thumbnailURL: String? = nil
    ) -> Outcome {
        .success(MediaMetadata(
            title: title,
            durationSeconds: durationSeconds,
            isPlaylist: false,
            sourceURL: sourceURL,
            thumbnailURL: thumbnailURL,
            extractor: extractor
        ))
    }

    public func probe(
        _ url: String,
        context: ExtractorContext,
        onWait _: (@Sendable (Date?) -> Void)?
    ) async -> Outcome {
        let (result, delay) = box.mutate { state -> (Outcome, Duration) in
            state.probedURLs.append(url)
            state.probedContexts.append(context)
            let next = state.queued.isEmpty ? state.fallback : state.queued.removeFirst()
            return (next, state.perProbeDelay)
        }
        if delay != .zero {
            try? await Task.sleep(for: delay)
        }
        return result
    }

    public func probePlaylist(
        _: String,
        context: ExtractorContext,
        onWait _: (@Sendable (Date?) -> Void)?
    ) async -> PlaylistOutcome {
        let (result, delay) = box.mutate { state -> (PlaylistOutcome, Duration) in
            state.playlistContexts.append(context)
            let next = state.playlistQueued.isEmpty ? state.playlistFallback : state.playlistQueued.removeFirst()
            return (next, state.perProbeDelay)
        }
        if delay != .zero {
            try? await Task.sleep(for: delay)
        }
        return result
    }
}
