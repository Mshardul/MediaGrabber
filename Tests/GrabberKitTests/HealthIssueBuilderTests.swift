@testable import GrabberKit
import XCTest

final class HealthIssueBuilderTests: XCTestCase {
    private let youTube = RateHost(urlString: "https://youtube.com/a")
    private let vimeo = RateHost(urlString: "https://vimeo.com/a")
    private let until = Date(timeIntervalSince1970: 1000)

    private func build(_ change: (inout HealthInputs) -> Void) -> [HealthIssue] {
        var inputs = HealthInputs()
        change(&inputs)
        let youTube = youTube
        return HealthIssueBuilder.issues(for: inputs) { $0 == youTube ? "YouTube" : "Vimeo" }
    }

    private func rate(_ state: RateState, single: Bool = false) -> HostRateDisplayState {
        HostRateDisplayState(state: state, lastErrorKey: nil, concurrencyReducedToOne: single)
    }

    private var paused: RateState {
        .circuitOpen(since: until, strikes: 3)
    }

    private var cooling: RateState {
        .cooldown(until: until, strikes: 1)
    }

    private func tool() -> ToolInfo {
        ToolInfo(path: URL(fileURLWithPath: "/tool"), version: "1")
    }

    private func report(ytDlp: Bool = true, ffmpeg: Bool = true, ffprobe: Bool = true) -> EnvironmentReport {
        EnvironmentReport(
            ytDlp: ytDlp ? tool() : nil,
            ffmpeg: ffmpeg ? tool() : nil,
            ffprobe: ffprobe ? tool() : nil
        )
    }

    private func assertDamaged(
        _ issues: [HealthIssue],
        level: HealthLevel,
        sentence: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let damaged = HealthIssue(
            id: .damagedCopy,
            category: .tools,
            level: level,
            title: "This copy of MediaGrabber is damaged",
            sentence: sentence,
            action: .downloadAgain
        )
        XCTAssertEqual(issues, [damaged], file: file, line: line)
    }

    func test_nothingWrong_isEmpty() {
        let issues = build {
            $0.shield = .running(port: 1)
            $0.tools = report()
        }
        XCTAssertEqual(issues, [])
    }

    func test_unknownInputs_raiseNothing() {
        XCTAssertEqual(build { _ in }, [])
    }

    func test_offline_isBlockedWithCheckAgain() {
        XCTAssertEqual(build { $0.isOnline = false }, [HealthIssue(
            id: .offline,
            category: .connection,
            level: .blocked,
            title: "You're offline",
            sentence: "Downloads continue when you're back online.",
            action: .checkConnection
        )])
    }

    func test_pausedSite_isBlockedWithRetry() {
        XCTAssertEqual(build { $0.hostRates = [vimeo: rate(paused)] }, [HealthIssue(
            id: .sitePaused(vimeo),
            category: .connection,
            level: .blocked,
            title: "Vimeo is paused",
            sentence: "Vimeo keeps limiting requests. Try again later, or turn off your VPN.",
            action: .retrySite(vimeo)
        )])
    }

    func test_coolingSite_isWarningWithCountdownAndNoAction() {
        XCTAssertEqual(build { $0.hostRates = [youTube: rate(cooling)] }, [HealthIssue(
            id: .siteCooling(youTube),
            category: .connection,
            level: .warning,
            title: "YouTube is cooling down",
            sentence: "Downloads from YouTube resume in",
            countdownUntil: until
        )])
    }

    func test_singleLaneSite_isWarningWithNoAction() {
        XCTAssertEqual(build { $0.hostRates = [youTube: rate(.normal, single: true)] }, [HealthIssue(
            id: .siteSingleLane(youTube),
            category: .connection,
            level: .warning,
            title: "YouTube downloads run one at a time",
            sentence: "This helps avoid more limits."
        )])
    }

    func test_coolingSingleLaneSite_listsBoth() {
        let issues = build { $0.hostRates = [youTube: rate(cooling, single: true)] }
        XCTAssertEqual(issues.map(\.id), [.siteCooling(youTube), .siteSingleLane(youTube)])
    }

    func test_siteStillSlowedAfterCooldown_keepsOnlyTheSingleLaneWarning() {
        var limiter = RateLimiter(tuning: .default, preferencesCap: 6)
        limiter.recordStrike(host: youTube, retryAfter: 30, lastErrorKey: "rate_limited", now: until)
        let summary = limiter.displaySummary(now: until.addingTimeInterval(31))
        XCTAssertEqual(build { $0.hostRates = summary }.map(\.id), [.siteSingleLane(youTube)])
    }

    func test_pausedSite_doesNotClaimItsDownloadsRun() {
        let issues = build { $0.hostRates = [youTube: rate(paused, single: true)] }
        XCTAssertEqual(issues.map(\.id), [.sitePaused(youTube)])
    }

    func test_twoPausedSites_giveTwoIssuesWithOwnRetry() {
        let issues = build { $0.hostRates = [youTube: rate(paused), vimeo: rate(paused)] }
        XCTAssertEqual(issues.map(\.id), [.sitePaused(vimeo), .sitePaused(youTube)])
        XCTAssertEqual(issues.map(\.action), [.retrySite(vimeo), .retrySite(youTube)])
    }

    func test_pausedAndCoolingSites_keepSeparateTruthfulSentences() {
        let issues = build { $0.hostRates = [youTube: rate(cooling), vimeo: rate(paused)] }
        XCTAssertEqual(issues.map(\.sentence), [
            "Vimeo keeps limiting requests. Try again later, or turn off your VPN.",
            "Downloads from YouTube resume in"
        ])
    }

    func test_stoppedCheck_isProblemWithRestart() {
        XCTAssertEqual(build { $0.shield = .down }, [HealthIssue(
            id: .checkStopped,
            category: .tools,
            level: .problem,
            title: "YouTube check stopped",
            sentence: "Some YouTube downloads may fail or be lower quality.",
            action: .restartCheck
        )])
    }

    func test_restartingCheck_isWarningWithNoAction() {
        XCTAssertEqual(build { $0.shield = .restarting }, [HealthIssue(
            id: .checkRestarting,
            category: .tools,
            level: .warning,
            title: "YouTube check restarting",
            sentence: "It stopped unexpectedly and is starting again."
        )])
    }

    func test_cannotReplaceItself_offersMove() {
        XCTAssertEqual(build { $0.canReplaceItself = false }, [HealthIssue(
            id: .cannotUpdateHere,
            category: .tools,
            level: .warning,
            title: "MediaGrabber can't update itself here",
            sentence: "Move it into Applications to keep it up to date. Your downloads stay where they are.",
            action: .moveToApplications
        )])
    }

    func test_unsavedList_offersShowFile() {
        let url = URL(fileURLWithPath: "/list.json")
        XCTAssertEqual(build { $0.unsavedListFile = url }, [HealthIssue(
            id: .listNotSaved,
            category: .storage,
            level: .problem,
            title: "The download list isn't being saved",
            sentence: "Move the old file, then reopen MediaGrabber.",
            action: .showFile(url)
        )])
    }

    func test_missingDownloader_isBlockedDamagedCopy() {
        assertDamaged(
            build { $0.tools = report(ytDlp: false) },
            level: .blocked,
            sentence: "The downloader is missing. Downloads can't start."
        )
    }

    func test_missingMediaTools_isBlockedDamagedCopy() {
        assertDamaged(
            build { $0.tools = report(ffmpeg: false) },
            level: .blocked,
            sentence: "The media tools are missing. Downloads can't start."
        )
    }

    func test_missingCheckOnly_isProblem() {
        assertDamaged(
            build { $0.shield = .missing },
            level: .problem,
            sentence: "The YouTube check is missing. YouTube downloads may fail."
        )
    }

    func test_missingFileChecker_isProblem() {
        assertDamaged(
            build { $0.tools = report(ffprobe: false) },
            level: .problem,
            sentence: "The file checker is missing. Finished files can't be checked."
        )
    }

    func test_severalMissingParts_areOneIssue() {
        assertDamaged(
            build {
                $0.tools = report(ytDlp: false)
                $0.shield = .missing
            },
            level: .blocked,
            sentence: "The downloader and the YouTube check are missing. Downloads can't start."
        )
        assertDamaged(
            build {
                $0.tools = report(ytDlp: false, ffmpeg: false, ffprobe: false)
                $0.shield = .missing
            },
            level: .blocked,
            sentence: "The downloader, the media tools, the file checker and the YouTube check are missing. "
                + "Downloads can't start."
        )
        assertDamaged(
            build {
                $0.tools = report(ffprobe: false)
                $0.shield = .missing
            },
            level: .problem,
            sentence: "The file checker and the YouTube check are missing. "
                + "Finished files can't be checked, and YouTube downloads may fail."
        )
    }
}
