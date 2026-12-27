import GrabberKit

extension JobState {
    // What "Restart failed" acts on, so the button and the action cannot disagree.
    var isFailedOrCancelled: Bool {
        switch self {
        case .failed, .cancelled:
            true
        default:
            false
        }
    }
}
