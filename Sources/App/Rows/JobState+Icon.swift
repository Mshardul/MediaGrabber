import GrabberKit

extension JobState {
    var iconKind: IconKind {
        switch self {
        case .queued: .stateQueued
        case .probing, .running: .stateProbing
        case .paused: .statePaused
        case .waitingForNetwork: .stateWaitingForNetwork
        case .cooldown: .stateCooldown
        case .awaitingNameChoice: .question
        case .completed: .stateCompleted
        case .cancelled: .stateCancelled
        case .failed: .stateFailed
        }
    }

    var iconLabel: String {
        switch self {
        case .queued: "Queued"
        case .probing: "Probing"
        case .running: "Downloading"
        case .paused: "Paused"
        case .waitingForNetwork: "Waiting for network"
        case .cooldown: "Cooling down"
        case .awaitingNameChoice: "Needs a choice"
        case .completed: "Saved"
        case .cancelled: "Cancelled"
        case .failed: "Failed"
        }
    }
}
