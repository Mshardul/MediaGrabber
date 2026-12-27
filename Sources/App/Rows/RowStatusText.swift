import Foundation
import GrabberKit

enum RowStatusText {
    static func text(for snapshot: JobSnapshot) -> String {
        switch snapshot.state {
        case .queued: "Queued"
        case .probing: "Probing"
        case .running: "Downloading"
        case .paused: "Paused"
        case .waitingForNetwork: "Waiting for network"
        case .cooldown: "Cooling down"
        case .completed: "Saved"
        case .cancelled: "Cancelled"
        case .failed: "Failed"
        }
    }
}

enum RowRemarkText {
    static func text(
        for snapshot: JobSnapshot,
        queuePosition: Int?,
        rate: HostRateDisplayState?,
        vpnActive: Bool = false,
        shieldStatus: ShieldStatus = .missing,
        now: Date = .now
    ) -> String {
        switch snapshot.state {
        case .queued:
            queued(snapshot, queuePosition: queuePosition, rate: rate, now: now)
        case .waitingForNetwork:
            "No connection"
        case let .cooldown(until):
            "Try again in " + CountdownFormat.mmss(until: until, now: now)
        case let .failed(errorClass):
            sentence(for: errorClass, snapshot: snapshot, vpnActive: vpnActive, shieldStatus: shieldStatus)
        case .probing:
            if let until = snapshot.probeWaitUntil {
                "Waiting to check the link · " + CountdownFormat.mmss(until: until, now: now)
            } else {
                ""
            }
        case .running, .paused, .completed, .cancelled:
            ""
        }
    }

    // The time the remark counts down to, so the table knows which rows to redraw each second.
    static func countdownDeadline(for snapshot: JobSnapshot, rate: HostRateDisplayState?) -> Date? {
        switch snapshot.state {
        case .queued:
            if case .circuitOpen = rate?.state {
                return nil
            }
            if case let .cooldown(until, _) = rate?.state {
                return until
            }
            return snapshot.attempt > 0 ? snapshot.cooldownUntil : nil
        case let .cooldown(until):
            return until
        case .probing:
            return snapshot.probeWaitUntil
        default:
            return nil
        }
    }

    private static func queued(
        _ snapshot: JobSnapshot,
        queuePosition: Int?,
        rate: HostRateDisplayState?,
        now: Date
    ) -> String {
        if case .circuitOpen = rate?.state {
            return "Rate-limited"
        }
        if case let .cooldown(until, _) = rate?.state {
            return "Try again in " + CountdownFormat.mmss(until: until, now: now)
        }
        if snapshot.attempt > 0, let until = snapshot.cooldownUntil, until > now {
            return "Try again in " + CountdownFormat.mmss(until: until, now: now)
        }
        if let queuePosition {
            return "#\(queuePosition)"
        }
        return ""
    }

    private static func sentence(
        for errorClass: ErrorClass,
        snapshot: JobSnapshot,
        vpnActive: Bool,
        shieldStatus: ShieldStatus
    ) -> String {
        if case .botCheck = errorClass {
            return BotCheckCopy.sentence(
                vpnActive: vpnActive,
                shieldStatus: shieldStatus,
                isYouTube: snapshot.rateHost.canonical == "youtube",
                advice: snapshot.signInAdvice
            )
        }
        return SignInCopy.sentence(for: errorClass, advice: snapshot.signInAdvice)
            ?? errorClass.presentation.sentence
    }
}
