# Preferences and Diagnostics Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking. Tick a task's boxes when the user accepts it.

**Goal:** Preferences and Diagnostics match their design and report only true things (mg-090, 271, 319, 320, 322, 323, 324, 325, 341, 342).

**Architecture:** Each behaviour gets a small model or policy type that is unit-tested, with the views reading from it. The engine gains two entry points: apply a changed download limit, and report its diagnostic facts.

**Tech Stack:** Swift, SwiftUI with AppKit grid, XCTest, Sparkle.

**Spec:** [2026-12-29-preferences-diagnostics-design.md](../../specs/archived/2026-12-29-preferences-diagnostics-design.md). Screens: [design-system](../../../design-system.md) §4.6, §4.7, §4.9 and `docs/mockups/screens/preferences*.html`.

## Global Constraints

- [AGENTS.md](../../../../AGENTS.md) and [coding-standards](../../../coding-standards.md) apply to every task.
- Use `make` only, never `xcodebuild`.
- Write each task's tests with its code. `make fix` and `make test` run once, in the last task.
- No new dependency. One main type per file. Comments are one line, only for why. No ticket ids in code or UI text.
- A change removes what it makes unused.
- A new user-facing sentence goes into [copy-audit.md](../../../copy-audit.md) in the same task.
- A new preference goes into `Preferences.ownedKeys` unless the task says otherwise.
- A new engine protocol method is added to `DummyEngine`, both `FakeEngine` types and `DownloadEngine`.

## Review Focus

1. Turning the speed limit on with no saved number: the limit becomes 2000, not zero (Task 2).
2. A proxy with a user name and password, or an IPv6 host: accepted (Task 2).
3. Double-clicking a row whose file was moved: the File moved notice, nothing opens (Task 5).
4. Sharing with no log files yet: only files that have content are listed and zipped (Task 7).
5. Damaged saved last-check data: reads Not checked yet and is logged (Task 7).

---

### Task 1: Download limit applies at once

**Files:**

- Modify: `Sources/GrabberKit/Download/DownloadEngineProtocol.swift`, `DownloadEngine+RateControl.swift`
- Create: `Sources/App/AppModelDownloadLimit.swift`
- Modify: `Sources/App/Alerts/AlertItem.swift`, `AlertCenter.swift`, `AppModelDiagnostics.swift` (`resetAllSettings`), `Preferences/Panes/DownloadsPane.swift`
- Delete: `Sources/App/Preferences/ConcurrencyNote.swift`, `Tests/AppUnitTests/ConcurrencyNoteTests.swift`
- Test: `Tests/GrabberKitTests/ConcurrencyLimitTests.swift`, `Tests/AppUnitTests/AppModelDownloadLimitTests.swift`, `AlertCenterTests.swift`

**Interfaces — Produces:**

- `func applyConcurrencyLimit() async` on `DownloadEngineProtocol`
- `func setMaxConcurrentDownloads(_ value: Int) async` on `AppModel`
- `AlertItem.replaceKey: String?` (default `nil`); `AlertCenter.enqueue` first removes items with the same non-nil key

- [x] **Step 1: Tests.**
  - `test_raisedLimit_startsAWaitingJob`: limit 1, two queued jobs, set limit 2, call `applyConcurrencyLimit()`, both are running.
  - `test_loweredLimit_stopsNothing`: two running, limit 1, both still running.
  - `test_loweredBelowRunning_raisesOneTimedWarning`: 3 running, set 2 then 1, exactly one alert, text `3 still running; the new limit applies as they finish.`, level `.warning`, `staysUntilClosed == false`.
  - `test_limitAtOrAboveRunning_raisesNone`.
  - `test_resetAllSettings_appliesTheLimit`: the fake engine records the call.
- [x] **Step 2: Engine.** `applyConcurrencyLimit()` sets `rateLimiter.setPreferencesCap(cap)`, bumps, emits a snapshot, evaluates the schedule.
- [x] **Step 3: App.** `setMaxConcurrentDownloads` saves the preference, awaits the engine, then alerts with `replaceKey: "download-limit"`. The stepper calls it; `resetAllSettings` applies the limit too. Remove the note view and its test; drop `PrefGroup`'s `notice` only if no pane still uses it.

### Task 2: Network pane

**Files:**

- Modify: `Sources/GrabberKit/Model/Preferences.swift`, `Download/DownloadEngine+Launch.swift`
- Create: `Sources/GrabberKit/Model/ProxyAddress.swift`
- Modify: `Sources/App/Preferences/PreferenceFieldCommit.swift`, `Panes/NetworkPane.swift`, `Controls/PrefTextField.swift`
- Test: `Tests/GrabberKitTests/ProxyAddressTests.swift`, `PreferencesTests.swift`, `Tests/AppUnitTests/PreferenceFieldCommitTests.swift`

**Interfaces — Produces:**

- `Preferences.isSpeedLimitOn: Bool` (key `mg.isSpeedLimitOn`; unset reads `speedLimitKBps > 0`; setting `true` with 0 saved writes 2000), `Preferences.effectiveSpeedLimitKBps: Int` (0 when off)
- `enum ProxyAddress { static func isValid(_ text: String) -> Bool }`
- `enum FieldCommit<Value: Equatable>: Equatable { case accepted(Value), rejected(reason: String) }`
- `PreferenceFieldCommit.proxy(draft:) -> FieldCommit<String?>`, `.speedLimit(draft:) -> FieldCommit<Int>`
- `PrefTextField(…, suffix: String? = nil, isInvalid: Bool = false)`

- [x] **Step 1: Tests.**
  - Valid: `http://proxy.local`, `socks5h://10.0.0.1:1080`, `proxy.local:8080`, `http://user:p%40ss@host:3128`, `[::1]:8080`.
  - Invalid: `proxy.local`, `ftp://host`, `host:0`, `host:65536`, `http://`, `ho st:80`.
  - Blank proxy is `.accepted(nil)`; a bad one is `.rejected(reason: "That proxy address isn't valid.")`.
  - Speed `1` and `100000` accepted; `0`, `100001`, `12.5`, `abc`, blank rejected with `Speed limit must be a whole number from 1 to 100000.`
  - `test_turningLimitOnWithNoNumber_writes2000`, `test_turningLimitOff_keepsNumber_andEffectiveIsZero`, `test_savedNonZeroLimit_readsOn`.
- [x] **Step 2: Model.** Add the preference and the validator; launch arguments read `effectiveSpeedLimitKBps`.
- [x] **Step 3: Pane.** Rows: Proxy server (placeholder `No proxy`), Force IPv4, Limit download speed (`OnOffSegment`), Speed limit (field, suffix `KB/s`, disabled at 45% opacity while Off, shows 2000 when none saved). Commit on submit and focus loss; a rejection marks the field with a danger border, raises a timed Warning alert with the reason, and saves nothing.

### Task 3: Updates pane

**Files:**

- Modify: `Sources/App/About/AppUpdating.swift`, `SparkleAppUpdating.swift`, `AppModel.swift`, `AppModelInstall.swift`, `Preferences/Panes/UpdatesPane.swift`, `GrabberKit/Logging/LogEvent.swift`, `LogEvent+Fields.swift`
- Create: `Sources/App/Preferences/UpdateRow.swift`, `Sources/App/About/SparkleUpdaterDelegate.swift`
- Test: `Tests/AppUnitTests/UpdateRowTests.swift`, `AppModelUpdatingTests.swift`

**Interfaces — Produces:**

- On `AppUpdating`: `var onVersionFound: (@MainActor (String?) -> Void)? { get set }`, `func checkSilently()`
- `AppModel.availableUpdateVersion: String?` (read-only outside)
- `struct UpdateRow: Equatable { let versionText: String; let buttonTitle: String; static func make(current: String, found: String?) -> UpdateRow }`

- [x] **Step 1: Tests.**
  - `make("1.0.0", nil)` → `1.0.0` / `Check`; `make("1.0.0", "1.4")` → `1.0.0 → 1.4` / `Update`.
  - `test_foundVersion_reachesTheModel`; `test_noUpdate_clearsIt`.
  - `test_launch_checksSilentlyOnlyWithAutomaticChecksOn`.
  - `test_cannotReplaceItself_neverChecks`.
- [x] **Step 2: Updater.** The delegate reports `displayVersionString` on a found update and `nil` on none; an aborted check logs `.updateCheckFailed(error:)` at warn and leaves the value. `checkSilently()` calls `checkForUpdateInformation()`.
- [x] **Step 3: Pane.** Group Version: one row, the version read-only beside the button inside one control; either title calls `checkForUpdates()`. Group Automatic updates: `Check for updates automatically`. Cannot replace itself: button disabled, group line `InstallLocation.updateBlockedMessage`.

### Task 4: Appearance, Licenses, Advanced and the licence dialog

**Files:**

- Modify: `Sources/GrabberKit/Licenses/LicenseCatalog.swift`, `scripts/fetch-tools.sh`, `GrabberKit/Logging/LogEvent*.swift`
- Modify: `Sources/App/AppModelInstall.swift`, `AppModel.swift`, `AppModelConfirmer.swift` (`isDialogPresented`), `MainWindow.swift`, `Preferences/Panes/LicensesPane.swift`, `AppearancePane.swift`, `AdvancedPane.swift`
- Create: `Sources/App/Dialogs/LongTextDialog.swift`, `ScrollingText.swift`, `Sources/App/LicenseDocument.swift`
- Test: `Tests/GrabberKitTests/LicenseCatalogTests.swift`, `Tests/AppUnitTests/AppModelLicenseTests.swift` (the two licence tests move here from `AppModelUpdatingTests`)

**Interfaces — Produces:**

- `LicenseEntry.projectURL: URL`; a first entry `id: "mediagrabber"`, `name: "MediaGrabber"`, `licenseName: "MIT-licensed"`
- `struct LicenseDocument: Equatable { let title, licenseName, text: String; let projectURL: URL }`
- `AppModel.presentedLicense: LicenseDocument?`, `func openLicense(id: String, in bundle: Bundle = .main) async` (replaces `openLicenseText`)
- `LongTextDialog(title: String, subtitle: String, text: String, projectURL: URL?, onClose: () -> Void)`, reusable without a project link

- [x] **Step 1: Tests.**
  - `expectedIDs` gains `mediagrabber`; every entry has an `https` `projectURL`.
  - `test_everyEntryHasABundledText`: each `textFile` exists in the built app's `Licenses` folder and is not empty.
  - `test_openLicense_presentsTheBundledText`.
  - `test_openLicense_missingText_logsAndShowsNotice`: title `Couldn't open the license`, message `Its text is missing from this copy of MediaGrabber.`; `presentedLicense` stays `nil`.
- [x] **Step 2: Catalogue and bundle.** Project pages: yt-dlp `https://github.com/yt-dlp/yt-dlp`, FFmpeg `https://ffmpeg.org`, LAME `https://lame.sourceforge.io`, Node `https://nodejs.org`, YouTube check helper `https://github.com/Brainicism/bgutil-ytdlp-pot-provider`, Sparkle `https://sparkle-project.org`, MediaGrabber `https://github.com/Mshardul/MediaGrabber`. `fetch-tools.sh` copies `LICENSE` to `$licenses/mediagrabber.txt` and fails if it is missing.
- [x] **Step 3: Dialog.** Info mark, title = part name, licence name under it, text in one `NSTextView` (selectable, scrolls), **Project page** (opens through `openURLSink`) and a filled **Close**. Esc and Return close it. Add the new notice to the design-system wording table.
- [x] **Step 4: Panes.** Licenses: one unlabelled group, each row `Read <licenseName>`; remove `appLicenseLine` and the MIT fact. Appearance: swatch outline 2pt `--accent` at 2pt offset. Advanced: match its mockup; change only what differs.

### Task 5: Open on double-click

**Files:**

- Modify: `Sources/GrabberKit/Model/Preferences.swift`, `Sources/App/Preferences/Panes/DownloadsPane.swift`, `Table/DownloadsGridController.swift`, `DownloadsGridView.swift`, `AppModelRowActions.swift`, `AppModel.swift`
- Create: `Sources/App/Sharing/MediaOpening.swift`, `WorkspaceMediaOpening.swift`
- Test: `Tests/AppUnitTests/AppModelDoubleClickTests.swift`

**Interfaces — Produces:**

- `Preferences.opensOnDoubleClick: Bool` (false), `videoPlayerID: String?`, `audioPlayerID: String?` (bundle identifiers; nil = default app)
- `struct PlayerApp: Equatable, Sendable { let bundleID, name: String }`
- `protocol MediaOpening { func players(for type: MediaType) -> [PlayerApp]; func applicationURL(bundleID: String) -> URL?; func open(_ file: URL, with application: URL?) async -> Bool }`
- `AppModel.openFinishedRow(_ id: UUID) async`

- [x] **Step 1: Tests.**
  - Switch off → nothing opens. Running or failed row → nothing.
  - Video row opens with the video player; audio row with the audio player; unset → `application == nil`.
  - Gone player → opens with `nil` and alerts `The chosen player is gone, so the file opened in the default app.`
  - No output file on disk → `AppModelDialogs.revealMissingConfirmation()`, nothing opens.
  - Several output files → the first that exists.
  - Open fails → logged, and a Warning alert `Couldn't open that file.`
- [x] **Step 2: Model and opener** (`NSWorkspace`, `UTType.movie` / `.audio`).
- [x] **Step 3: Table and pane.** `doubleAction` on the grid calls back with a child row's id; headers and the checkbox column ignore it. Group After downloading with the three rows; each picker's first row is `Default app`.

### Task 6: Diagnostics rows, Logs merge, report a problem

**Files:**

- Modify: `Sources/GrabberKit/Download/DownloadEngineProtocol.swift`, `DownloadEngine+ClientFailover.swift`, `DownloadEngine.swift`
- Create: `Sources/GrabberKit/Download/EngineDiagnostics.swift`, `Sources/App/Preferences/Diagnostics/DiagnosticsFacts.swift`, `DiagnosticRow.swift`
- Move: `DiagnosticsPane.swift` and `AppLogReader.swift` into that folder; split `DiagnosticsPaneModel.swift` out
- Modify: `PreferencesPane.swift`, `PreferencesView.swift`, `About/AboutView.swift`, `About/DeveloperView.swift`
- Delete: `Sources/App/Preferences/Panes/LogsPane.swift`
- Test: `Tests/GrabberKitTests/EngineDiagnosticsTests.swift`, `Tests/AppUnitTests/DiagnosticsFactsTests.swift`, `PreferencesPaneTests.swift`, `RailIconTests.swift`

**Interfaces — Produces:**

- `public struct EngineDiagnostics: Sendable, Equatable { let helperPort: Int?; let clientOrder: [String]; let lastClient: String? }`; `func diagnostics() async -> EngineDiagnostics`
- `struct DiagnosticRow: Equatable { let label, value: String; let level: HealthLevel? }`
- `struct DiagnosticsFacts { let health, technical: [DiagnosticRow]; var reportText: String; static func make(appVersion: String, lastCheck: LastCheck?, inputs: HealthInputs, signIn: String, engine: EngineDiagnostics, now: Date) -> DiagnosticsFacts }`
- `struct LastCheck: Codable, Equatable { let passed: Bool; let date: Date }` in its own file, stored in Task 7
- `ProjectLinks.problemReport` = `<repo>/issues/new?template=problem-report.yml`, beside the existing repository links

- [x] **Step 1: Tests.**
  - Health labels in order: MediaGrabber, Last check, Downloader, Media tools, YouTube check, Browser sign-in, Connection, Slowdowns.
  - No check → `Not checked yet`; otherwise `Passed, 2 minutes ago` / `Failed, …`.
  - Tools `Working` / `Not found`; helper `Running`, `Restarting`, `Not running`, `Missing`; connection `Online` / `Offline`; no slowed site → `None`, else the site names.
  - Sign-in: `Not used`; `Safari, readable`; `Safari, not readable`; `<Browser>, not installed`; else the browser name.
  - Technical: Helper port `127.0.0.1:<port>` or `None`; Client order joined by `, `; Detected client or `None yet`.
  - Report text holds every health and technical row.
  - Engine: after a preview, `lastClient` is the client it used.
- [x] **Step 2: Engine facts and the facts type.** Health inputs come from `healthController.inputs`.
- [x] **Step 3: Pane.** Four groups per §4.7; Technical details closed with line `Always included in the copied report.`; Run check in the header; rows built on open and rebuilt when the inputs change. Logs rows (Log files, Verbose logging) move here; remove the `.logs` case and pane.
- [x] **Step 4: Report a problem.** The pane button opens `ProjectLinks.problemReport`. About's Diagnostics row becomes `Report a problem`, subtitle `Opens Diagnostics, where you can send a report.`, button `Report a problem`.

### Task 7: Truthful check, copy and share

**Files:**

- Create: `Sources/App/Preferences/Diagnostics/LastCheckStore.swift`
- Modify: `DiagnosticsPaneModel.swift`, `AppModel.swift`, `GrabberKit/Onboarding/OnboardingInstaller.swift`, its construction sites, `GrabberKit/Diagnostics/DiagnosticBundle.swift`, `GrabberKit/App/Confirming.swift`, `Dialogs/ConfirmationDialog.swift`, `AppModelDialogs.swift`, `PRIVACY.md`, `Resources/Privacy.txt`
- Test: `Tests/AppUnitTests/DiagnosticsPaneTests.swift`, `LastCheckStoreTests.swift`, `Tests/GrabberKitTests/DiagnosticBundleTests.swift`, `OnboardingInstallerTests.swift`

**Interfaces:**

- Consumes: `DiagnosticsFacts`, `LastCheck`
- Produces:
  - `struct LastCheckStore { init(defaults: UserDefaults, log: LogWriter); func load() async -> LastCheck?; func save(_ check: LastCheck) }` (key `mg.lastCheck`, not in `ownedKeys`)
  - `OnboardingInstaller.init(…, onCheckFinished: (@MainActor (Bool) -> Void)? = nil)`
  - `public struct BundleEntry: Sendable { let name, contents: String }`; `DiagnosticBundle.entries(appLogTail:jobLog:report:) -> [BundleEntry]`; `DiagnosticBundle.archive(_ entries:, date: Date) -> Data`
  - `ConfirmationRequest.items: [String]` (default empty), shown under the message, not collapsed

- [x] **Step 1: Tests.**
  - Run check probes the tools first and uses that path; a tool missing then found is picked up on the next run.
  - A failed run writes a redacted link-check line to the app log.
  - Both outcomes are saved with the time; onboarding's check saves too; Reset settings keeps it.
  - Damaged saved data loads as `nil` and logs.
  - Copy report raises the healthy alert `Report copied.`
  - Share asks `Share these files?` / `Zipped into one file.`, `items` like `report.txt, 1 KB`; Cancel shares nothing; an empty log or no job log is left out.
  - Zip entries carry the passed date, not zero.
- [x] **Step 2: Store, probe per run, onboarding hook.** The default `makeCanaryProbe` passes the app log writer.
- [x] **Step 3: Bundle, dialog items, alert.** Buttons Cancel and Share, info kind.
- [x] **Step 4: Privacy.** Add `The result and time of the last Diagnostics check are saved on your Mac.` to both privacy files.

### Task 8: Screens, documents, verification

**Files:**

- Modify: `Sources/App/Screenshots/Scenes/PreferencesScenes.swift`, `Dummy/*`, `docs/copy-audit.md`, `docs/architecture.md`

- [x] **Step 1: Scenes** for: network with a bad proxy and with the limit off, updates with a version found, licence dialog, share dialog, diagnostics before any check and with technical details open. Remove Logs scenes.
- [x] **Step 2: Documents.** Copy audit lists every new sentence; architecture names the new types that change how pieces fit.
- [x] **Step 3:** `make fix`, expect success. Fix what it reports.
- [x] **Step 4:** `make test`, expect all pass.
- [x] **Step 5:** `make screenshots FLOW=Preferences` (confirm the flow name in [development.md](../../../development.md)); compare with the mockups.
- [x] **Step 6:** Review the changes against [coding-standards](../../../coding-standards.md), then report every failure and skipped step.
