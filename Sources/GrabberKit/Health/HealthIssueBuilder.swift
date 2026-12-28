import Foundation

public enum HealthIssueBuilder {
    public static func issues(for inputs: HealthInputs, siteName: (RateHost) -> String) -> [HealthIssue] {
        connectionIssues(inputs, siteName: siteName) + toolIssues(inputs) + storageIssues(inputs)
    }

    private static func connectionIssues(_ inputs: HealthInputs, siteName: (RateHost) -> String) -> [HealthIssue] {
        var issues: [HealthIssue] = []
        if !inputs.isOnline {
            issues.append(HealthIssue(
                id: .offline,
                category: .connection,
                level: .blocked,
                title: "You're offline",
                sentence: "Downloads continue when you're back online.",
                action: .checkConnection
            ))
        }
        for (host, rate) in inputs.hostRates.sorted(by: { $0.key.canonical < $1.key.canonical }) {
            issues += siteIssues(host, rate, name: siteName(host))
        }
        return issues
    }

    private static func siteIssues(_ host: RateHost, _ rate: HostRateDisplayState, name: String) -> [HealthIssue] {
        var issues: [HealthIssue] = []
        var isPaused = false
        switch rate.state {
        case .normal:
            break
        case let .cooldown(until, _):
            // The view appends the live countdown, so the sentence stops before the time.
            issues.append(HealthIssue(
                id: .siteCooling(host),
                category: .connection,
                level: .warning,
                title: "\(name) is cooling down",
                sentence: "Downloads from \(name) resume in",
                countdownUntil: until
            ))
        case .circuitOpen:
            isPaused = true
            issues.append(HealthIssue(
                id: .sitePaused(host),
                category: .connection,
                level: .blocked,
                title: "\(name) is paused",
                sentence: "\(name) keeps limiting requests. Try again later, or turn off your VPN.",
                action: .retrySite(host)
            ))
        }
        // A paused site runs nothing, so saying its downloads run one at a time would be untrue.
        if rate.concurrencyReducedToOne, !isPaused {
            issues.append(HealthIssue(
                id: .siteSingleLane(host),
                category: .connection,
                level: .warning,
                title: "\(name) downloads run one at a time",
                sentence: "This helps avoid more limits."
            ))
        }
        return issues
    }

    private static func toolIssues(_ inputs: HealthInputs) -> [HealthIssue] {
        var issues: [HealthIssue] = []
        if let damaged = damagedCopy(inputs) {
            issues.append(damaged)
        }
        switch inputs.shield {
        case .down:
            issues.append(HealthIssue(
                id: .checkStopped,
                category: .tools,
                level: .problem,
                title: "YouTube check stopped",
                sentence: "Some YouTube downloads may fail or be lower quality.",
                action: .restartCheck
            ))
        case .restarting:
            issues.append(HealthIssue(
                id: .checkRestarting,
                category: .tools,
                level: .warning,
                title: "YouTube check restarting",
                sentence: "It stopped unexpectedly and is starting again."
            ))
        case .running, .missing, nil:
            break
        }
        if !inputs.canReplaceItself {
            issues.append(HealthIssue(
                id: .cannotUpdateHere,
                category: .tools,
                level: .warning,
                title: "MediaGrabber can't update itself here",
                sentence: "Move it into Applications to keep it up to date. Your downloads stay where they are.",
                action: .moveToApplications
            ))
        }
        return issues
    }

    private static func damagedCopy(_ inputs: HealthInputs) -> HealthIssue? {
        let lacksDownloader = inputs.tools.map { $0.ytDlp == nil } ?? false
        let lacksMediaTools = inputs.tools.map { $0.ffmpeg == nil } ?? false
        let lacksFileChecker = inputs.tools.map { $0.ffprobe == nil } ?? false
        let lacksCheck = inputs.shield == .missing

        let missing = [
            (lacksDownloader, "the downloader"),
            (lacksMediaTools, "the media tools"),
            (lacksFileChecker, "the file checker"),
            (lacksCheck, "the YouTube check")
        ].filter(\.0).map(\.1)
        guard !missing.isEmpty else { return nil }

        let isBlocked = lacksDownloader || lacksMediaTools
        let consequence = if isBlocked {
            "Downloads can't start."
        } else if lacksFileChecker, lacksCheck {
            "Finished files can't be checked, and YouTube downloads may fail."
        } else if lacksFileChecker {
            "Finished files can't be checked."
        } else {
            "YouTube downloads may fail."
        }
        // "The media tools" is plural even when it is the only part missing.
        let verb = missing.count > 1 || lacksMediaTools ? "are" : "is"
        let list = spoken(missing)
        return HealthIssue(
            id: .damagedCopy,
            category: .tools,
            level: isBlocked ? .blocked : .problem,
            title: "This copy of MediaGrabber is damaged",
            sentence: "\(list.prefix(1).uppercased() + list.dropFirst()) \(verb) missing. \(consequence)",
            action: .downloadAgain
        )
    }

    private static func spoken(_ parts: [String]) -> String {
        guard parts.count > 1, let last = parts.last else { return parts.joined() }
        return "\(parts.dropLast().joined(separator: ", ")) and \(last)"
    }

    private static func storageIssues(_ inputs: HealthInputs) -> [HealthIssue] {
        guard let file = inputs.unsavedListFile else { return [] }
        return [HealthIssue(
            id: .listNotSaved,
            category: .storage,
            level: .problem,
            title: "The download list isn't being saved",
            sentence: "Move the old file, then reopen MediaGrabber.",
            action: .showFile(file)
        )]
    }
}
