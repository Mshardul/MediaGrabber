# Health chips, issue dialogs, alerts and one dialog card — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Four health chips with issue dialogs, bottom-right alerts, one card for every dialog, and no YouTube check setup.

**Architecture:** A pure builder in `GrabberKit` turns `HealthInputs` into `[HealthIssue]`; a tracker orders them and reports what is new and cleared. Views only display that list. One `DialogCard` view holds every dialog, and the toast centre becomes the alert centre.

**Tech Stack:** Swift, SwiftUI, XCTest, Tuist through `make`.

**Spec:** [2026-12-28-health-alerts-dialogs-design.md](../../specs/archived/2026-12-28-health-alerts-dialogs-design.md). Read it with design system §3.5, §3.7, §4.1, §4.4 and §4.9.

## Global Constraints

- Follow [AGENTS.md](../../../../AGENTS.md) and [coding standards](../../../coding-standards.md): one main type per file, logic out of views, comments one line and only why, no ticket numbers in code or UI copy, no silent errors.
- Run no git commands. Each task ends with `make fix` then `make test`; while working, narrow with `make test ONLY=Target/Suite`. Never run `xcodebuild`.
- Remove everything a change makes unused.
- User-facing sentences are copied exactly from design system §4.1 and §4.9. They must be true for their cause.
- The bottom banner stays unchanged.
- Never change a test only to make it pass. A test that pins behaviour the spec replaces is rewritten to the new behaviour.
- A new screen, state or dialog gets a screenshot scene.

## Review Focus

1. A second press on an action while it runs (Retry now, Restart, Check again): nothing happens. Tested in Task 7.
2. An issue clears while its dialog is open: the row goes, and the dialog shows "No problems found." when empty. Tested in Task 7.
3. Several paused sites at once: one issue each, and resetting one leaves the others. Tested in Task 2 and Task 7.
4. A large playlist finishing: one alert, not one per video. Tested in Task 6.
5. A second question arriving while a dialog is open: it waits and appears after. Tested in Task 5.

---

### Task 1: Level marks on health (mg-210)

**Files:**

- Create: `Sources/GrabberKit/Health/HealthLevel.swift`, `Sources/App/Chrome/HealthLevel+Icon.swift`
- Test: `Tests/AppUnitTests/HealthLevelTests.swift`, `Tests/AppUnitTests/IconPaletteTests.swift`

**Interfaces:**

- Produces: `public enum HealthLevel: Int, Comparable, Sendable, CaseIterable { case healthy, warning, problem, blocked }`; `HealthLevel.iconKind: IconKind`.

The bundled level drawings and the `healthy`, `warning`, `problem`, `blocked` colour tokens already exist.

- [x] **Step 1:** Write tests: `test_levels_orderByHarm` (`.healthy < .warning < .problem < .blocked`); `test_eachLevelHasItsOwnDrawing` (the four `iconKind`s are `.levelHealthy`, `.levelWarning`, `.levelProblem`, `.levelBlocked`); `test_levelColoursDifferInEveryPalette` (for every palette, the four `IconPalette.primary` values are distinct and none equals `accent`).
- [x] **Step 2:** `make test ONLY=AppUnitTests/HealthLevelTests`. Expected: build failure, `HealthLevel` not found.
- [x] **Step 3:** Add the enum and the mapping. If the colour test fails for a palette, fix that token in `Palette.swift`, keeping the mockup `tokens.css` value as the source.
- [x] **Step 4:** `make fix && make test`. Expected: PASS.

### Task 2: Health core (mg-244)

**Files:**

- Create in `Sources/GrabberKit/Health/`: `HealthCategory.swift`, `HealthIssue.swift`, `HealthInputs.swift`, `HealthIssueBuilder.swift`, `HealthTracker.swift`
- Test: `Tests/GrabberKitTests/HealthIssueBuilderTests.swift`, `Tests/GrabberKitTests/HealthTrackerTests.swift`

**Interfaces:**

- Consumes: `HealthLevel`, `RateHost`, `HostRateDisplayState`, `ShieldStatus`, `EnvironmentReport`.
- Produces:

```swift
public enum HealthCategory: CaseIterable, Sendable { case connection, signIn, tools, storage }

public struct HealthIssue: Identifiable, Equatable, Sendable {
    public enum ID: Hashable, Sendable {
        case offline, sitePaused(RateHost), siteCooling(RateHost), siteSingleLane(RateHost)
        case damagedCopy, checkStopped, checkRestarting, cannotUpdateHere, listNotSaved
    }
    public enum Action: Equatable, Sendable {
        case checkConnection, retrySite(RateHost), restartCheck, downloadAgain, moveToApplications, showFile(URL)
    }
    public let id: ID
    public let category: HealthCategory
    public let level: HealthLevel
    public let title: String
    public let sentence: String
    public let action: Action?
    public let countdownUntil: Date?
}

public struct HealthInputs: Equatable, Sendable {
    public var isOnline = true
    public var hostRates: [RateHost: HostRateDisplayState] = [:]
    public var shield: ShieldStatus?
    public var tools: EnvironmentReport?
    public var canReplaceItself = true
    public var unsavedListFile: URL?
}

public enum HealthIssueBuilder {
    public static func issues(for inputs: HealthInputs, siteName: (RateHost) -> String) -> [HealthIssue]
}

public struct HealthTracker: Sendable {
    public struct Change: Equatable, Sendable { public let appeared: [HealthIssue]; public let cleared: [HealthIssue.ID] }
    public private(set) var issues: [HealthIssue]
    public mutating func update(_ current: [HealthIssue], at now: Date) -> Change
    public func issues(in category: HealthCategory) -> [HealthIssue]
    public func level(of category: HealthCategory) -> HealthLevel
}
```

`siteName` is passed in because `SiteNames` belongs to the app. A cooldown sentence holds no time; the view appends the countdown from `countdownUntil`, giving "Downloads from _Site_ resume in 4:29".

- [x] **Step 1:** Write builder tests, one per row of the spec's issue table, asserting id, category, level, title, sentence and action with the §4.1 wording. Add:
  - `test_nothingWrong_isEmpty`
  - `test_twoPausedSites_giveTwoIssuesWithOwnRetry`
  - `test_pausedAndCoolingSites_keepSeparateTruthfulSentences`
  - `test_missingDownloader_isBlockedDamagedCopy` with sentence naming what is missing and "Downloads can't start."
  - `test_missingCheckOnly_isProblem` ("The YouTube check is missing. YouTube downloads may fail.")
  - `test_missingFileChecker_isProblem` ("The file checker is missing. Finished files can't be checked.")
  - `test_severalMissingParts_areOneIssue`
  - `test_unknownInputs_raiseNothing` (`shield == nil`, `tools == nil`)
  - `test_unsavedList_offersShowFile` (title "The download list isn't being saved")
- [x] **Step 2:** Write tracker tests: `test_ordersBySeverityThenNewest`, `test_reportsAppearedAndCleared`, `test_sameIdentityKeepsFirstSeenWhenWordingChanges` (not reported as appeared again), `test_levelOfEmptyCategoryIsHealthy`.
- [x] **Step 3:** `make test ONLY=GrabberKitTests/HealthIssueBuilderTests`. Expected: build failure.
- [x] **Step 4:** Implement the types. The builder does no I/O.
- [x] **Step 5:** `make fix && make test`. Expected: PASS.

### Task 3: Four chips (mg-244, mg-210)

**Files:**

- Modify: `Sources/App/Chrome/HealthController.swift`, `Sources/App/Chrome/HealthStrip.swift`, `Sources/App/MainWindow.swift`, `Sources/App/AppModel.swift`, `Sources/App/AppModelInstall.swift`, `Sources/App/MediaGrabberApp+SaveNotices.swift`
- Create: `Sources/App/Chrome/HealthChip.swift` (moved out of `HealthStrip.swift`)
- Test: `Tests/AppUnitTests/HealthControllerTests.swift` (rewritten), scenes in `Sources/App/Screenshots/Scenes/`

**Interfaces:**

- Consumes: Task 2.
- Produces:

```swift
struct HealthChip: Identifiable, Equatable {
    var id: HealthCategory { category }
    let category: HealthCategory
    let level: HealthLevel?   // nil until the first checks arrive
    let isBusy: Bool
}

@MainActor @Observable final class HealthController {
    private(set) var chips: [HealthChip]
    var inputs: HealthInputs
    func update(snapshot: QueueSnapshot, now: Date)
    func update(tools: EnvironmentReport, canReplaceItself: Bool, now: Date)
    func listCannotBeSaved(file: URL, now: Date)
    func issues(in category: HealthCategory) -> [HealthIssue]
    func setBusy(_ busy: Bool, for id: HealthIssue.ID)
    func isBusy(_ id: HealthIssue.ID) -> Bool
}
```

- [x] **Step 1:** Rewrite the controller tests: `test_fourChipsAlwaysInOrder` (connection, signIn, tools, storage); `test_beforeFirstChecks_chipsAreNeutral` (`level == nil`); `test_healthyAfterBothChecks`; `test_chipShowsWorstLevelOfItsCategory`; `test_busyIssueMakesItsChipBusy`; `test_unsavedListMakesStorageAProblem`.
- [x] **Step 2:** `make test ONLY=AppUnitTests/HealthControllerTests`. Expected: FAIL.
- [x] **Step 3:** Reshape the controller over `HealthTracker`. Feed tool report and `canReplaceItself` from `refreshOnboardingState()` and `onboardingFinished()`; replace `listCannotBeSaved = true` with the new call.
- [x] **Step 4:** Draw each chip as category icon (`.connection`, `.signIn`, `.tools`, `.storage`), category name and level mark, spoken as name plus level. Remove `DotState`, `ChipInteraction`, `PopoverKind` and the per-chip action code in `MainWindow`; chips take `onOpen: (HealthCategory) -> Void`, wired in Task 7. Keep `HostRatePopover.swift` until Task 7 removes it if nothing else still needs it to build.
- [x] **Step 5:** Update the health screenshot scenes to the four chips.
- [x] **Step 6:** `make fix && make test`. Expected: PASS.

### Task 4: Remove YouTube check setup (mg-257)

**Files:**

- Delete: `Sources/App/Shield/ShieldSetupController.swift`, `ShieldSetupSheet.swift`, `Sources/App/Home/YouTubeCheckNudge.swift`, `Sources/GrabberKit/Onboarding/ShieldInstaller.swift`, `Tests/AppUnitTests/ShieldSetupControllerTests.swift`, `Tests/GrabberKitTests/ShieldInstallerTests.swift`
- Modify: `Sources/App/Shield/ShieldPromptButton.swift`, `AppModel.swift`, `AppModelPlaylist.swift`, `AppModelQueueFlow.swift`, `AppModelEmptyState.swift`, `HomeView.swift`, `MainWindow.swift`, `OnboardingView.swift`, `OnboardingInstaller.swift`, screenshot composition, stage and scenes
- Test: `AppModelShieldPromptTests.swift`, `OnboardingInstallerTests.swift`

**Interfaces:**

- Produces: `AppModel.offersCheckRestart: Bool`, true after a failed YouTube link check with a bot check while `shield == .down`. `OnboardingStepID` keeps only `.testRun`.

- [x] **Step 1:** Rewrite the tests: `test_stoppedCheck_offersRestart`; `test_missingCheck_offersNothing`; `test_runningCheck_offersNothing`; onboarding `check()` reports only the test run.
- [x] **Step 2:** `make test ONLY=AppUnitTests/AppModelShieldPromptTests`. Expected: FAIL.
- [x] **Step 3:** Delete the files and every reference, including the `mg.youtubeCheckNudgeDismissed` preference and the `onboarding.setUpShield` hook. `ShieldPromptButton` offers only "Restart the YouTube check". `ShieldStatus.missing` stays.
- [x] **Step 4:** `grep -rniE '"[^"]*set ?up' Sources` and reword any remaining sentence that tells the user to set something up. "Let's get you set up." is the onboarding headline and stays.
- [x] **Step 5:** `make fix && make test`. Expected: PASS.

### Task 5: One dialog card (mg-015)

**Files:**

- Create: `Sources/App/Dialogs/DialogCard.swift`, `DialogWidth.swift`, `PasscodeDialog.swift`
- Modify: `Sources/GrabberKit/App/Confirming.swift`, `QuitCoordinator.swift`, `UninstallCopy` file, `Sources/App/ConfirmationDialog.swift` (move into `Dialogs/`), `AppModelDialogs.swift`, `AppModelInstall.swift`, `Sources/App/Sharing/SharePresenter.swift`, `MainWindow.swift`
- Delete: `Sources/App/Passcode/PasscodeSheet.swift`, `Sources/App/Chrome/SkinnedSheet.swift`
- Test: `ConfirmationTests.swift`, `QuitCoordinatorTests.swift`, new `DialogWordingTests.swift`, `DialogWidthTests.swift`

**Interfaces:**

- Produces:

```swift
public enum DialogKind: Sendable { case info, warning, error }
// ConfirmationRequest gains: public let kind: DialogKind (default .info; .error when isDestructive)
//                            public let details: String? (default nil)
struct DialogCard<Content: View, Buttons: View>: View {
    init(title: String, mark: IconKind, onClose: (() -> Void)?, @ViewBuilder content: () -> Content,
         @ViewBuilder buttons: () -> Buttons)
}
enum DialogWidth { static func points(forWindowWidth width: CGFloat) -> CGFloat } // <960: 420, <1440: 460, else 520
```

`SharePresenter` takes a failure closure and no longer builds its own alert.

- [x] **Step 1:** Write `DialogWordingTests`, one case per row of §4.9 asserting kind, title, message, cancel and confirm titles. Rows the app cannot raise yet (none expected) are listed in the test's failure output, not skipped. Add `test_quitMessageIsTheSameForEveryHalt`, `test_removeManyStatesTheCount`, `test_uninstallDropsLastSentenceWhenNothingUnfinished`, `test_saveFailedQuitKeepsSentencesInDetails`.
- [x] **Step 2:** Write `DialogWidthTests` for 820, 959, 960, 1439, 1440; and `test_secondQuestionWaitsForTheFirst` in `ConfirmationTests`.
- [x] **Step 3:** `make test ONLY=AppUnitTests/DialogWordingTests`. Expected: FAIL.
- [x] **Step 4:** Implement the card: header, hairline, body, hairline, buttons; bands padded `s5`; scrim of `ground` at 0.6; Return presses the filled button, Esc cancels; `.isModal`; appears at once under Reduce Motion. `WindowlessAlert` stays for questions with no window. `removeConfirmation` takes `count: Int`.
- [x] **Step 5:** Present the passcode through the same card and overlay; keep `submitPasscode` and `cancelPasscodePrompt` unchanged.
- [x] **Step 6:** Update dialog screenshot scenes. `make fix && make test`. Expected: PASS.

### Task 6: Alerts (mg-217)

**Files:**

- Create in `Sources/App/Alerts/`: `AlertItem.swift`, `AlertCenter.swift`, `AlertHost.swift`, `PlaylistSavedSummary.swift`
- Delete: `Sources/App/Toasts/ToastCenter.swift`, `ToastHost.swift`
- Modify: every `toastCenter.enqueue` caller, `AppModelJobTransitions.swift`, `MainWindow.swift`
- Test: `ToastCenterTests.swift` renamed `AlertCenterTests.swift`, new `PlaylistSavedSummaryTests.swift`, `AppModelJobTransitionsTests.swift`

**Interfaces:**

- Consumes: `HealthLevel`.
- Produces:

```swift
struct AlertItem: Identifiable, Sendable {
    let id: UUID
    let level: HealthLevel
    let text: String
    let actionTitle: String?
    let action: (@Sendable () async -> Void)?
    let staysUntilClosed: Bool
}
@MainActor @Observable final class AlertCenter {
    init(autoDismissDelay: Duration = .seconds(4))
    private(set) var items: [AlertItem]   // every live alert, newest first
    var shown: [AlertItem]                // at most three, newest first
    func enqueue(_ item: AlertItem)
    func dismiss(_ id: UUID)
    func takeUnannounced() -> [AlertItem]
}
enum PlaylistSavedSummary {
    static func finished(previous: [PlaylistGroupSnapshot], current: [PlaylistGroupSnapshot]) -> [PlaylistGroupSnapshot]
}
```

A timed alert's clock starts the first time it is in `shown`.

- [x] **Step 1:** Write centre tests: `test_showsNewestThree`, `test_pushedOutUntimedAlertReturnsWhenASlotFrees`, `test_hiddenTimedAlertDoesNotExpire`, `test_timedAlertExpiresAfterShowing`, `test_eachAlertIsAnnouncedOnce`, `test_dismissRemovesOnlyThatAlert`.
- [x] **Step 2:** Write summary tests: a group reaching `completedCount == totalCount` with no failures is returned once; one with failures is not; one already complete in `previous` or absent from it (launch) is not.
- [x] **Step 3:** Write transition tests: `test_playlistChildCompletion_raisesNoOwnAlert`, `test_hundredItemPlaylist_raisesOneAlert` with text "_Title_: 100 videos saved", action "Reveal".
- [x] **Step 4:** `make test ONLY=AppUnitTests/AlertCenterTests`. Expected: FAIL.
- [x] **Step 5:** Implement. The host is 360pt wide, 16pt from the right edge, level mark first, action under the text and right-aligned, a close button on every alert, slide from the right (opacity under Reduce Motion), and keeps the banner inset. Levels and timing for existing callers follow the spec's table. "Reveal" for a playlist reveals its saved files.
- [x] **Step 6:** Update alert screenshot scenes. `make fix && make test`. Expected: PASS.

### Task 7: Issues dialog and actions (mg-243)

**Files:**

- Create: `Sources/App/Chrome/IssuesDialog.swift`, `Sources/App/Chrome/AppModel+HealthActions.swift`
- Delete: `Sources/App/Chrome/HostRatePopover.swift`
- Modify: `AppModel.swift`, `MainWindow.swift`, `AppModelDiagnostics.swift`, `DownloadEngineProtocol.swift`, `DownloadEngine+RateControl.swift`, `NetworkPathMonitoring.swift`, test fakes of both
- Test: new `HealthActionsTests.swift`, `Tests/GrabberKitTests` engine network test, screenshot scenes

**Interfaces:**

- Consumes: Tasks 3, 5, 6.
- Produces: `AppModel.openHealthCategory: HealthCategory?`; `AppModel.run(_ action: HealthIssue.Action, for id: HealthIssue.ID) async`; `NetworkPathMonitoring.currentlyOnline: Bool { get }`; `DownloadEngineProtocol.recheckNetwork() async -> Bool` (applies the current path and returns it).

- [x] **Step 1:** Write `HealthActionsTests`, success and failure for each action: `restartCheck` (failure alert "Couldn't restart the YouTube check."), `checkConnection` (still offline alerts "Still offline."), `retrySite` (only that host), `downloadAgain` (opens `https://github.com/Mshardul/MediaGrabber/releases/latest`; failure to open alerts), `moveToApplications` (runs the existing move flow), `showFile`. Add `test_secondPressWhileRunningDoesNothing`, `test_failedActionKeepsTheIssueListed`, `test_clearedIssueLeavesTheOpenDialog`.
- [x] **Step 2:** Write the engine test: `recheckNetwork` with a fake monitor reporting online resumes parked jobs.
- [x] **Step 3:** `make test ONLY=AppUnitTests/HealthActionsTests`. Expected: FAIL.
- [x] **Step 4:** Implement the actions, marking busy around each. URL opening goes through an injected closure so tests open nothing. `resetAllCircuits` stays for the banner; `restartShield` moves here if the banner and prompt still reach it.
- [x] **Step 5:** Build the dialog on `DialogCard`: title is the category name, header mark is the category's worst level, close button and Esc, no button row. Each row is mark, title, sentence, then the action right-aligned under it: main style for Blocked and Problem, standard for Warning, compact height. Empty shows "No problems found." A confirmation raised by an action draws above it; alerts draw above both.
- [x] **Step 6:** Add scenes for: healthy, several, busy, damaged, offline, restarting, unsaved list. Compare with `docs/mockups/screens/chrome-issues.html`.
- [x] **Step 7:** `make fix && make test`. Expected: PASS. Then `make screenshots` and check chips, dialogs and alerts in both themes.

## After the tasks

- Update [state-flow.md](../../../state-flow.md) if `recheckNetwork` adds a transition, and [architecture.md](../../../architecture.md) for the health core and alert centre.
- Review the whole change against [coding standards](../../../coding-standards.md).
- The six tickets move to `completed` only when the user accepts the code.
