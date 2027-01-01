import Foundation
import GrabberKit

public final class FakeQueuePersisting: QueuePersisting, @unchecked Sendable {
    private struct State {
        var queueSaves: [[PersistedJob]] = []
        var historySaves: [[PersistedJob]] = []
        var columnSaves: [ColumnConfig] = []
        var playlistGroupSaves: [[PersistedPlaylistGroup]] = []
        var flushes = 0
        var flushFailures: [String] = []
        var cannedPlaylistGroups: [PersistedPlaylistGroup] = []
        var loadedCleanly = true
    }

    public var didLoadCleanly: Bool {
        box.read { $0.loadedCleanly }
    }

    public func stubDamagedLoad() {
        box.mutate { $0.loadedCleanly = false }
    }

    private let box = LockedBox(State())

    public init() {}

    public var columnSaves: [ColumnConfig] {
        box.read { $0.columnSaves }
    }

    public var playlistGroupSaves: [[PersistedPlaylistGroup]] {
        box.read { $0.playlistGroupSaves }
    }

    public var flushCount: Int {
        box.read { $0.flushes }
    }

    public var lastQueueSave: [PersistedJob]? {
        box.read { $0.queueSaves.last }
    }

    public var lastHistorySave: [PersistedJob]? {
        box.read { $0.historySaves.last }
    }

    public func stubPlaylistGroups(_ groups: [PersistedPlaylistGroup]) {
        box.mutate { $0.cannedPlaylistGroups = groups }
    }

    public func saveQueue(_ jobs: [PersistedJob]) {
        box.mutate { $0.queueSaves.append(jobs) }
    }

    public func saveHistory(_ jobs: [PersistedJob]) {
        box.mutate { $0.historySaves.append(jobs) }
    }

    public func saveColumns(_ config: ColumnConfig) {
        box.mutate { $0.columnSaves.append(config) }
    }

    public func savePlaylistGroups(_ groups: [PersistedPlaylistGroup]) {
        box.mutate { $0.playlistGroupSaves.append(groups) }
    }

    public func stubFlushFailures(_ sentences: [String]) {
        box.mutate { $0.flushFailures = sentences }
    }

    public func flushNow() async -> [String] {
        box.mutate { state in
            state.flushes += 1
            return state.flushFailures
        }
    }

    public func disableWrites() {}

    public func loadQueue() -> [PersistedJob] {
        []
    }

    public func loadHistory() -> [PersistedJob] {
        []
    }

    public func loadPlaylistGroups() -> [PersistedPlaylistGroup] {
        box.read { $0.cannedPlaylistGroups }
    }
}
