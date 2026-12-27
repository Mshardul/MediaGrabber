import Foundation
import GrabberKit
import Observation

@MainActor
@Observable
final class RowModel: Identifiable {
    let id: UUID

    private(set) var snapshot: JobSnapshot

    // Cached display strings — recomputed on patch only when their source field changed.
    private(set) var statusText = ""
    private(set) var remarkText = ""
    private(set) var speedText = ""
    private(set) var etaText = ""
    private(set) var formattedSize = "—"
    private(set) var formattedDuration = "—"
    private(set) var siteLabel = "—"
    private(set) var typeLabel = ""
    private(set) var qualityLabel = ""
    private(set) var queueBadge: String?
    private(set) var rateDisplay: HostRateDisplayState?

    // Queue position for stable sort tiebreaking; nil when not queued.
    private(set) var queuePosition: Int?

    // Test hook: how many times display strings were recomputed.
    private(set) var recomputeCount = 0

    // Live Preferences.maxAutoRetries; AppModel threads it in on every apply.
    private var maxAutoRetries: Int
    private var vpnActive: Bool
    private var shieldStatus: ShieldStatus

    // Empty unless the row failed.
    var failureReason: String {
        if case .failed = snapshot.state {
            remarkText
        } else {
            ""
        }
    }

    var isCountingDown: Bool {
        RowRemarkText.countdownDeadline(for: snapshot, rate: rateDisplay) != nil
    }

    // Read at draw time: the cached text does not move between engine updates.
    func liveRemark(now: Date = .now) -> String {
        guard isCountingDown else { return remarkText }
        return Self.remark(
            for: snapshot,
            queuePosition: queuePosition,
            rate: rateDisplay,
            vpnActive: vpnActive,
            shieldStatus: shieldStatus,
            now: now
        )
    }

    var hostCooldownDeadline: Date? {
        if case let .cooldown(until, _) = rateDisplay?.state {
            return until
        }
        return nil
    }

    init(
        _ snapshot: JobSnapshot,
        queuePosition: Int?,
        maxAutoRetries: Int = 5,
        rate: HostRateDisplayState? = nil,
        vpnActive: Bool = false,
        shieldStatus: ShieldStatus = .missing
    ) {
        id = snapshot.id
        self.snapshot = snapshot
        self.maxAutoRetries = maxAutoRetries
        self.vpnActive = vpnActive
        self.shieldStatus = shieldStatus
        rateDisplay = rate
        self.queuePosition = queuePosition
        recomputeAll(queuePosition: queuePosition)
    }

    // Returns true if anything changed; any field can be shown, sorted or filtered by.
    @discardableResult
    func patch(
        _ next: JobSnapshot,
        queuePosition: Int?,
        maxAutoRetries: Int = 5,
        rate: HostRateDisplayState? = nil,
        vpnActive: Bool = false,
        shieldStatus: ShieldStatus = .missing
    ) -> Bool {
        let changed = snapshot != next
            || self.queuePosition != queuePosition
            || self.maxAutoRetries != maxAutoRetries
            || self.vpnActive != vpnActive
            || self.shieldStatus != shieldStatus
            || rateDisplay != rate
        snapshot = next
        self.maxAutoRetries = maxAutoRetries
        self.vpnActive = vpnActive
        self.shieldStatus = shieldStatus
        rateDisplay = rate
        self.queuePosition = queuePosition
        if changed {
            recomputeAll(queuePosition: queuePosition)
        }
        return changed
    }

    func patchProgress(fraction progress: DownloadProgress) {
        let known = snapshot
        snapshot = JobSnapshot(
            id: known.id, url: known.url, rateHost: known.rateHost, title: known.title,
            thumbnailURL: known.thumbnailURL, state: known.state,
            progress: progress, kind: known.kind, durationSeconds: known.durationSeconds,
            extractor: known.extractor, addedAt: known.addedAt, finishedAt: known.finishedAt,
            destFolder: known.destFolder, outputFiles: known.outputFiles,
            sizeBytes: known.sizeBytes ?? progress.totalBytes, actualQuality: known.actualQuality,
            attempt: known.attempt, cooldownUntil: known.cooldownUntil,
            playerClientUsed: known.playerClientUsed, playlistGroupID: known.playlistGroupID,
            playlistIndex: known.playlistIndex,
            integrityVerdict: known.integrityVerdict, availableActions: known.availableActions,
            probeWaitUntil: known.probeWaitUntil, signInAdvice: known.signInAdvice
        )
        statusText = Self.status(for: snapshot)
        speedText = Self.speed(for: snapshot)
        etaText = Self.eta(for: snapshot)
        formattedSize = Self.size(for: snapshot)
        recomputeCount += 1
    }

    private func recomputeAll(queuePosition: Int?) {
        statusText = Self.status(for: snapshot)
        remarkText = Self.remark(
            for: snapshot,
            queuePosition: queuePosition,
            rate: rateDisplay,
            vpnActive: vpnActive,
            shieldStatus: shieldStatus
        )
        speedText = Self.speed(for: snapshot)
        etaText = Self.eta(for: snapshot)
        formattedSize = Self.size(for: snapshot)
        formattedDuration = Self.duration(for: snapshot)
        siteLabel = Self.site(for: snapshot)
        typeLabel = Self.type(for: snapshot)
        qualityLabel = Self.quality(for: snapshot)
        queueBadge = Self.badge(for: snapshot, position: queuePosition)
        recomputeCount += 1
    }
}

// MARK: - Derivations

extension RowModel {
    static func status(for snapshot: JobSnapshot) -> String {
        RowStatusText.text(for: snapshot)
    }

    static func remark(
        for snapshot: JobSnapshot,
        queuePosition: Int?,
        rate: HostRateDisplayState? = nil,
        vpnActive: Bool = false,
        shieldStatus: ShieldStatus = .missing,
        now: Date = .now
    ) -> String {
        RowRemarkText.text(
            for: snapshot,
            queuePosition: queuePosition,
            rate: rate,
            vpnActive: vpnActive,
            shieldStatus: shieldStatus,
            now: now
        )
    }

    static func speed(for snapshot: JobSnapshot) -> String {
        guard snapshot.state == .running, let bytes = snapshot.progress?.speedBytesPerSec else {
            return ""
        }
        return byteString(Int64(bytes)) + "/s"
    }

    static func eta(for snapshot: JobSnapshot) -> String {
        guard snapshot.state == .running, let seconds = snapshot.progress?.etaSeconds else {
            return ""
        }
        return clockString(seconds)
    }

    static func size(for snapshot: JobSnapshot) -> String {
        guard let bytes = snapshot.sizeBytes else { return "—" }
        return byteString(bytes)
    }

    static func duration(for snapshot: JobSnapshot) -> String {
        guard let seconds = snapshot.durationSeconds else { return "—" }
        return clockString(seconds)
    }

    static func site(for snapshot: JobSnapshot) -> String {
        guard let extractor = snapshot.extractor else { return "—" }
        return SiteNames.display(extractor)
    }

    static func type(for snapshot: JobSnapshot) -> String {
        switch snapshot.kind {
        case .audio: "Audio"
        case .video: "Video"
        }
    }

    static func quality(for snapshot: JobSnapshot) -> String {
        switch snapshot.kind {
        case let .audio(format):
            format.rawValue
        case .video:
            snapshot.actualQuality ?? "—"
        }
    }

    static func badge(for snapshot: JobSnapshot, position: Int?) -> String? {
        guard snapshot.state == .queued, snapshot.attempt == 0, let position else { return nil }
        return "#\(position)"
    }

    private static func byteString(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }

    private static func clockString(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }
}
