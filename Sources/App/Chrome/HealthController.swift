import Foundation
import GrabberKit
import Observation

@MainActor
@Observable
final class HealthController {
    private(set) var chips: [HealthChip] = []
    // Nil until the first queue snapshot. A missing helper is a real status, not the startup value.
    private(set) var shieldStatus: ShieldStatus?
    // Set once when the unreadable list could not be copied; nothing is saved until the app is reopened.
    var listCannotBeSaved = false {
        didSet {
            if listCannotBeSaved, !chips.contains(where: { $0.id == Self.storageChip.id }) {
                chips.append(Self.storageChip)
            }
        }
    }

    private static let storageChip = HealthChip(
        id: "storage",
        label: "Storage · list not being saved",
        dot: .attention,
        interaction: .none
    )

    func update(snapshot: QueueSnapshot, now _: Date) {
        shieldStatus = snapshot.shieldStatus
        var next: [HealthChip] = [
            shieldChip(snapshot.shieldStatus)
        ]
        next.append(onlineChip(snapshot.isOnline))
        if let cooldown = hostRateChip(snapshot.hostRateSummary) {
            next.append(cooldown)
        }
        if listCannotBeSaved {
            next.append(Self.storageChip)
        }
        chips = next
    }

    func markBusy(chipID: String) {
        guard let index = chips.firstIndex(where: { $0.id == chipID }) else { return }
        guard case .refresh = chips[index].interaction else { return }
        chips[index].interaction = .refresh(isBusy: true)
    }

    func clearBusy(chipID: String) {
        guard let index = chips.firstIndex(where: { $0.id == chipID }) else { return }
        guard case .refresh = chips[index].interaction else { return }
        chips[index].interaction = .refresh(isBusy: false)
    }

    private func shieldChip(_ status: ShieldStatus) -> HealthChip {
        switch status {
        case .running:
            HealthChip(id: "shield", label: "YouTube check · on", dot: .ok, interaction: .none)
        case .down:
            HealthChip(
                id: "shield",
                label: "YouTube check · offline",
                dot: .attention,
                interaction: .refresh(isBusy: false)
            )
        case .missing:
            HealthChip(id: "shield", label: "YouTube check · not set up", dot: .attention, interaction: .setUp)
        case .restarting:
            HealthChip(
                id: "shield",
                label: "YouTube check · restarting",
                dot: .attention,
                interaction: .refresh(isBusy: true)
            )
        }
    }

    private func onlineChip(_ online: Bool) -> HealthChip {
        HealthChip(
            id: "online",
            label: online ? "online" : "offline",
            dot: online ? .ok : .attention,
            interaction: .none
        )
    }

    private func hostRateChip(_ summary: [RateHost: HostRateDisplayState]) -> HealthChip? {
        guard !summary.isEmpty else { return nil }
        if summary.count == 1, let (host, display) = summary.first {
            return oneHostChip(host, display)
        }
        var cooling = 0
        var paused = 0
        for display in summary.values {
            if case .cooldown = display.state {
                cooling += 1
            }
            if isCircuitOpen(display.state) {
                paused += 1
            }
        }
        guard let label = Self.hostRateLabel(cooling: cooling, paused: paused) else { return nil }
        return HealthChip(
            id: "host-rate",
            label: label,
            dot: .attention,
            interaction: .popover(.hostRate)
        )
    }

    private func oneHostChip(_ host: RateHost, _ display: HostRateDisplayState) -> HealthChip {
        let name = SiteNames.display(host.canonical)
        if case let .cooldown(until, _) = display.state {
            return HealthChip(
                id: "host-rate",
                label: name,
                dot: .attention,
                interaction: .popover(.hostRate),
                countdownUntil: until
            )
        }
        let label = isCircuitOpen(display.state) ? "\(name) — paused" : name
        return HealthChip(
            id: "host-rate",
            label: label,
            dot: .attention,
            interaction: .popover(.hostRate)
        )
    }

    private func isCircuitOpen(_ state: RateState) -> Bool {
        if case .circuitOpen = state {
            return true
        }
        return false
    }

    private static func hostRateLabel(cooling: Int, paused: Int) -> String? {
        let coolingText = "\(cooling) \(cooling == 1 ? "site" : "sites") cooling down"
        let pausedText = "\(paused) \(paused == 1 ? "site" : "sites") paused"
        return switch (cooling > 0, paused > 0) {
        case (true, false): coolingText
        case (false, true): pausedText
        case (true, true): "\(cooling) cooling down, \(paused) paused"
        case (false, false): nil
        }
    }
}
