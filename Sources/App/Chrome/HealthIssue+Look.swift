import Foundation
import GrabberKit

extension HealthIssue {
    // A cooldown's sentence stops before the time, which counts down here.
    func shownSentence(now: Date) -> String {
        guard let countdownUntil else { return sentence }
        return "\(sentence) \(CountdownFormat.mmss(until: countdownUntil, now: now))."
    }
}

extension HealthIssue.Action {
    var title: String {
        switch self {
        case .checkConnection: "Check again"
        case .retrySite: "Retry now"
        case .restartCheck: "Restart"
        case .downloadAgain: "Download again"
        case .moveToApplications: "Move to Applications"
        case .showFile: "Show file"
        }
    }
}
