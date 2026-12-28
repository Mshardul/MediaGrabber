import Foundation

public struct HealthIssue: Identifiable, Equatable, Sendable {
    public enum Identity: Hashable, Sendable {
        case offline, sitePaused(RateHost), siteCooling(RateHost), siteSingleLane(RateHost)
        case damagedCopy, checkStopped, checkRestarting, cannotUpdateHere, listNotSaved
    }

    public enum Action: Equatable, Sendable {
        case checkConnection, retrySite(RateHost), restartCheck, downloadAgain, moveToApplications, showFile(URL)
    }

    public let id: Identity
    public let category: HealthCategory
    public let level: HealthLevel
    public let title: String
    public let sentence: String
    public let action: Action?
    public let countdownUntil: Date?

    init(
        id: Identity,
        category: HealthCategory,
        level: HealthLevel,
        title: String,
        sentence: String,
        action: Action? = nil,
        countdownUntil: Date? = nil
    ) {
        self.id = id
        self.category = category
        self.level = level
        self.title = title
        self.sentence = sentence
        self.action = action
        self.countdownUntil = countdownUntil
    }
}
