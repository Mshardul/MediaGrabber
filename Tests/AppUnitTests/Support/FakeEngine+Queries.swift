import Foundation
@testable import GrabberKit
@testable import MediaGrabber
import TestSupport

extension FakeEngine {
    func resetCircuit(_ host: RateHost) async {
        box.mutate { $0.resetHosts.append(host) }
    }

    var resetHosts: [RateHost] {
        box.read { $0.resetHosts }
    }

    func recheckNetwork() async -> Bool {
        box.mutate { state in
            state.recheckCalls += 1
            return state.recheckResult
        }
    }

    func setRecheckResult(_ result: Bool) {
        box.mutate { $0.recheckResult = result }
    }

    var recheckCalls: Int {
        box.read { $0.recheckCalls }
    }

    var restartShieldCalls: Int {
        box.read { $0.restartShieldCalls }
    }

    func setRestartShieldGate(_ gate: @escaping @Sendable () async -> Void) {
        box.mutate { $0.restartShieldGate = gate }
    }

    func resetAllCircuits() async {}

    func diagnostics() async -> EngineDiagnostics {
        EngineDiagnostics(helperPort: 8421, clientOrder: ["web", "ios"], lastClient: "web")
    }

    func applyConcurrencyLimit() async {
        box.mutate { $0.limitAppliedCount += 1 }
    }

    var limitAppliedCount: Int {
        box.read { $0.limitAppliedCount }
    }

    func restartShield() async -> Bool {
        let gate = box.mutate { state in
            state.restartShieldCalls += 1
            return state.restartShieldGate
        }
        await gate?()
        return box.read { $0.restartShieldResult }
    }

    func setRestartShieldResult(_ result: Bool) {
        box.mutate { $0.restartShieldResult = result }
    }

    func restore(active _: [PersistedJob], history _: [PersistedJob]) async {
        let snapshot = box.mutate { state -> QueueSnapshot? in
            state.restoreCalled = true
            state.restoreCount += 1
            if let restoreSnapshot = state.restoreSnapshot {
                state.snapshot = restoreSnapshot
                return restoreSnapshot
            }
            return nil
        }
        if let snapshot {
            continuation.yield(.snapshot(snapshot))
        }
    }

    func upsertPlaylistGroup(_ group: PersistedPlaylistGroup) async {
        let snapshot = box.mutate { state -> QueueSnapshot in
            if let index = state.playlistGroups.firstIndex(where: { $0.id == group.id }) {
                state.playlistGroups[index] = group
            } else {
                state.playlistGroups.append(group)
            }
            state.persistence?.savePlaylistGroups(state.playlistGroups)
            state.snapshot = withGroups(state.snapshot, groups: state.playlistGroups)
            return state.snapshot
        }
        continuation.yield(.snapshot(snapshot))
    }

    func setPlaylistGroupCollapsed(id: UUID, _ collapsed: Bool) async {
        let snapshot = box.mutate { state -> QueueSnapshot in
            guard let index = state.playlistGroups.firstIndex(where: { $0.id == id }) else {
                return state.snapshot
            }
            state.playlistGroups[index].isCollapsed = collapsed
            state.persistence?.savePlaylistGroups(state.playlistGroups)
            state.snapshot = withGroups(state.snapshot, groups: state.playlistGroups)
            return state.snapshot
        }
        continuation.yield(.snapshot(snapshot))
    }

    func loadPlaylistGroupsFromPersistence() async {
        let snapshot = box.mutate { state -> QueueSnapshot in
            let loaded = state.persistence?.loadPlaylistGroups() ?? state.playlistGroups
            let live = Set(state.snapshot.jobs.compactMap(\.playlistGroupID))
            state.playlistGroups = loaded.filter { live.contains($0.id) }
            state.snapshot = withGroups(state.snapshot, groups: state.playlistGroups)
            return state.snapshot
        }
        continuation.yield(.snapshot(snapshot))
    }

    private func withGroups(
        _ snapshot: QueueSnapshot,
        groups: [PersistedPlaylistGroup]
    ) -> QueueSnapshot {
        QueueSnapshot(
            jobs: snapshot.jobs,
            revision: snapshot.revision + 1,
            queueHalt: snapshot.queueHalt,
            hostRateSummary: snapshot.hostRateSummary,
            isOnline: snapshot.isOnline,
            shieldStatus: snapshot.shieldStatus,
            playlistGroups: groups.map {
                PlaylistGroupSnapshot.rollup(from: snapshot.jobs, registry: $0)
            }
        )
    }
}
