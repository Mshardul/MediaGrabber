# Download Flow Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A download says Saved only when this job produced and delivered the file the user asked for, and every local failure is logged, named and cleaned up.

**Architecture:** yt-dlp works only in a per-job folder under a fixed short name and reports what it selected. The engine verifies that file, names it, publishes it with its own rename and stores a receipt. Name clashes are asked during the download.

**Tech Stack:** Swift 6, macOS 14, XCTest, bundled yt-dlp / ffmpeg / ffprobe, local fixture HTTP server.

**Spec:** [2026-12-29-download-flow-design.md](../specs/2026-12-29-download-flow-design.md). Findings: [2026-12-29-download-flow-review.md](../../../audit/report/2026-12-29-download-flow-review.md). Tickets: mg-352, mg-353, mg-355 to mg-363, mg-365, mg-267.

## Global Constraints

- Read [AGENTS.md](../../../AGENTS.md) and [coding-standards.md](../../coding-standards.md) first. Comments are one line, say why, and name no ticket or spec section.
- Build and test with `make` only. Tasks 9 to 13 write their tests with the code and run nothing; `make fix`, `make e2e` and `make test` run once, after Task 13.
- No git commands. No new dependency, suppression or lint setting change.
- Never change a test to make it pass. A test is corrected only where the intended rule changed.
- User-facing copy is true, plain and actionable, with no tool names. Each new sentence has a test.
- No task may add a network request or a second yt-dlp run per download.
- macOS deployment target 14.0. Markdown prose is one paragraph per line.
- After adding or removing files, run `mise exec -- tuist generate --no-open`.
- Other sessions edit this repository. Re-read a file before changing it; find code by symbol. A `Modify` list names the known files; the compiler finds the rest.

## Review Focus

1. A destination on an exFAT or network volume: publishing still refuses to overwrite, and Replace works without a Trash (Task 7).
2. A crash before the move with Replace chosen: the old file is never reported as the new one (Task 8).
3. A damaged `queue.json`: no working folder is deleted (Task 11).
4. Network lost while ffmpeg is merging: the merge finishes and nothing is downloaded again (Task 5).
5. A title with `/`, emoji or 300 characters: the predicted and published names agree (Task 6).

---

### Task 1: Failure classes

**Status:** Done

**Files:** Modify `Sources/GrabberKit/Download/ErrorClass.swift`, `ErrorSignatures.swift`, `ProgressParser.swift`, `ProbeFailureClassifier.swift`, the presentation files for `ErrorClass`. Test `FailurePresentationTests.swift`, `YouTubeErrorClassificationTests.swift`, `ProgressParserTests.swift`.

**Interfaces:** Produces `ErrorClass.mediaToolsUnavailable`, `.unfinishedFile`, `.fileCheckFailed`, `.nameTooLong`, `.destinationUnavailable`; none auto-retryable; sentences exactly as the spec table.

- [x] **Step 1:** Write one test per sentence, `test_postprocessingErrorIsNotUnknown`, `test_fileNameTooLongIsNameTooLong`, `test_unableToRenameIsNotPermission`, `test_warningWithA429DoesNotSetTheError`, `test_unableToDownloadWithNetworkSignatureStillCounts`. Run the three suites. Expected: FAIL.
- [x] **Step 2:** Implement. `classifyStderr` matches signatures only on `ERROR:` lines. Check every existing classification fixture; one that relies on a non-`ERROR:` line is listed explicitly in `ErrorSignatures`.
- [x] **Step 3:** `make fix` and the suites. Expected: PASS.

---

### Task 2: One yt-dlp launch builder

**Status:** Done

**Files:** Modify `YtDlpArguments.swift`, `DownloadEngineProtocol.swift`, `MetadataProbe.swift`, `Sources/GrabberKit/Onboarding/CanaryProbe.swift`. Test `YtDlpArgumentsTests.swift`, `MetadataProbeTests.swift`.

**Interfaces:** Produces `EngineDependencies.ffmpegURL: URL?` and `YtDlpArguments.toolFlags(ffmpegURL: URL?) -> [String]` returning `["--ignore-config", "--no-plugin-dirs", "--ffmpeg-location", path]`, placed before any `--plugin-dirs`.

- [x] **Step 1:** Write `test_everyLaunchIgnoresUserConfigAndPlugins`, `test_bundledPluginDirsComeAfterNoPluginDirs`, `test_videoSelectorPrefersH264` (the `-f` and `-S` of the spec's Video selection section, with and without a height and a language). Run the suites. Expected: FAIL.
- [x] **Step 2:** Add `ffmpegURL` to `EngineDependencies` and `.live`; put `toolFlags` on every launch; replace the video selector; drop `--no-warnings` from downloads.
- [x] **Step 3:** `make fix` and the suites. Expected: PASS.

---

### Task 3: Working folder, registry and download report

**Status:** Done

**Files:** Create `JobWorkFolder.swift`, `WorkFolderRegistry.swift`, `DownloadReport.swift` in `Sources/GrabberKit/Download/`. Modify `YtDlpArguments.swift`, `ProgressParser.swift`, `DownloadEngine+Launch.swift`, `ProcessRunner.swift` (working directory). Test `JobWorkFolderTests.swift`, `WorkFolderRegistryTests.swift`, `DownloadReportTests.swift`, `DownloadEngineTests.swift`.

**Interfaces:**

- Produces: `JobWorkFolder.prepare(jobID: UUID, destination: URL, locations: AppLocations) throws -> URL`, throwing `WorkFolderError.destinationUnavailable`; it records the folder in the registry.
- Produces: `WorkFolderRegistry.entries() throws -> [UUID: URL]`, `add(_:_:)`, `remove(_:)`, stored as `workfolders.json`.
- Produces: `ProcessLaunch.workingDirectory: URL?`
- Produces: `enum StreamInfo: Codable, Equatable, Sendable { case absent, codec(String), unknown }`; `struct SelectedStreams: Codable, Equatable, Sendable { var video: StreamInfo; var audio: StreamInfo }` (`"none"` is `.absent`, a missing key is `.unknown`).
- Produces: `struct MediaFields: Codable, Equatable, Sendable { var title: String; var id: String; var uploader: String?; var uploadDate: String?; var extractor: String?; var durationSeconds: Int? }`
- Produces: `enum DownloadReport: Equatable { case selected(MediaFields, SelectedStreams), postProcessing, finished(path: URL) }` and `DownloadReport.parse(_ line: String) -> DownloadReport?` reading `MGSEL|<json>`, `MGPOST|` and `MGFILE|<json>`.
- Produces: download argv `-o download.%(ext)s`, no `-P`, `--no-quiet`, `--print before_dl:…`, `post_process:MGPOST|`, `after_move:…`.

- [x] **Step 1:** Write `test_folderIsInApplicationSupportOnTheSameVolume`, `test_folderIsInTheDestinationOnAnotherVolume`, `test_missingDestinationFailsTheJob` (state is `.failed(.destinationUnavailable)`, not stuck running), `test_folderIsRegistered`, `test_parsesSelectedPostAndFinishedLines`, `test_noneAndMissingCodecDiffer`, `test_downloadArgvHoldsNoUserPath`, `test_missingDownloaderStillHaltsTheQueue`. Run the suites. Expected: FAIL.
- [x] **Step 2:** Implement. Compare `volumeIdentifierKey` through an injected closure. Set `isExcludedFromBackup` on `Working`. Check the downloader is executable before launching and report `launchFailed` as today.
- [x] **Step 3:** `make fix` and the suites. Expected: PASS.

---

### Task 4: Verify the finished file

**Status:** Done

**Files:** Modify `IntegrityCheck.swift`, `JobSnapshot.swift`, `RowStore.swift`, `RowStatusText.swift`. Test `IntegrityCheckTests.swift`, `RowStoreTests.swift`.

**Interfaces:**

- Produces: `IntegrityCheck.verify(file: URL, kind: DownloadKind, selected: SelectedStreams?, expectedDurationSeconds: Int?) async -> IntegrityResult`
- Produces: `IntegrityResult { verdict: IntegrityVerdict; actualQuality: String?; lengthChecked: Bool }`, with `IntegrityVerdict` `.passed`, `.unplayable`, `.couldNotCheck(toolsMissing: Bool)`.
- Produces: a job log line `Length not checked` when `lengthChecked` is false; the table row shows nothing for it.

- [x] **Step 1:** Write `test_videoWithoutVideoStreamFails`, `test_videoMissingSelectedAudioFails`, `test_selectionWithAbsentAudioPasses`, `test_unknownCodecDoesNotRequireAudio`, `test_coverPictureIsNotVideo`, `test_audioOnlySelectionPassesWithoutVideo`, `test_audioInTheWrongFormatFails`, `test_noExpectedDurationPassesWithLengthNotChecked`, `test_unreadableFileCouldNotCheck`, `test_missingFfprobeIsToolsMissing`, `test_uncheckedLengthIsWrittenToTheJobLog`. Run the suites. Expected: FAIL.
- [x] **Step 2:** Implement the spec's Verification rules. Keep the duration tolerance.
- [x] **Step 3:** `make fix` and the suites. Expected: PASS.

---

### Task 5: Stop the whole download, and protect finishing

**Status:** Done

**Files:** Modify `ProcessRunner.swift`, `DownloadEngine.swift`, `+ForceStart.swift`, `+RateControl.swift`, `+Launch.swift`, `JobSnapshot.swift`, `JobWorkFolder.swift`, `PotProviderProcess.swift` (shares the watchdog). Test `ProcessRunnerTests.swift`, `DownloadEngineTests.swift`, `JobWorkFolderTests.swift`.

**Interfaces:**

- Consumes: `DownloadReport.postProcessing`
- Produces: `JobSnapshot.isFinishing: Bool`; a finishing job is skipped by `parkForNetworkLoss` and eviction and does not offer Pause.
- Produces: `JobWorkFolder.removeHalfConverted(in folder: URL, format: AudioFormat)`.

- [x] **Step 1:** Write `test_stoppingKillsGrandchild`, `test_watchdogWritesNothingToStderr`, `test_resumeWaitsForTheCancelledRun`, `test_networkLossLeavesAFinishingJob`, `test_forceStartDoesNotEvictAFinishingJob`, `test_cancelWhileVerifyingCancels`, `test_halfConvertedAudioIsRemovedBeforeRelaunch`, `test_convertedAudioWithoutSourceIsKept`. Run the suites. Expected: FAIL.
- [x] **Step 2:** In the watchdog use `set -m; "$@" & child=$!; set +m`, signal `kill -- -"$child"` (and the group for `kill -9`), and `wait "$child"` with a background parent watcher instead of one-second polling. Await the previous run's task before starting a new one. A cancel during verification is a cancel, never a check failure.
- [x] **Step 3:** `make fix` and the suites. Expected: PASS.

---

### Task 6: The app names the file

**Status:** Done

**Files:** Modify `FilenameTemplate.swift`, `PasteFieldParts.swift`, `PreferenceFieldCommit.swift`, `DownloadsPane.swift`. Test `FilenameTemplateTests.swift`, `PreferencesTests.swift`.

**Interfaces:**

- Consumes: `MediaFields`
- Produces: `FilenameTemplate.render(_ template: String, fields: MediaFields, kind: DownloadKind, audioLanguage: AudioLanguage, fileExtension: String) -> String`, replacing `apply`; the preview builds `MediaFields` from `MediaMetadata`.
- Produces: `FilenameTemplate.isValid(_ template: String) -> Bool`: only known fields, has title or id, ends `.%(ext)s`, no leading `/`, no `..`.

- [x] **Step 1:** Write `test_longTitleIsCutToTwoHundredFortyUTF16UnitsOnACharacterBoundary`, `test_suffixStillFits`, `test_slashInTitleIsNotAFolder`, `test_leadingDotIsReplaced`, `test_emptyTitleBecomesTheID`, `test_formatFoldersAreKept`, `test_unknownFieldIsInvalid`, `test_storedInvalidFormatFallsBackAndLogs`, `test_invalidDraftKeepsTheLastValidFormat`. Run the suites. Expected: FAIL.
- [x] **Step 2:** Implement. The insert buttons and example of the custom format field stay in mg-267.
- [x] **Step 3:** `make fix` and the suites. Expected: PASS.

---

### Task 7: Publish and record

**Status:** Done, except that no test covers history being written before the queue (no seam to observe it)

**Files:** Create `FilePublisher.swift` in `Sources/GrabberKit/Download/`, `Receipt.swift` in `Sources/GrabberKit/Model/`. Modify `DownloadEngine+Mutations.swift`, `+Helpers.swift`, `+State.swift`, `+Retry.swift`, `+Launch.swift`, `DownloadEngine.swift`, `PersistedJob.swift`, `DownloadJob.swift`, `Persistence.swift`. Test `FilePublisherTests.swift`, `DownloadEngineTests.swift`, `PersistenceTests.swift`, new `DownloadMergeTests.swift`.

**Interfaces:**

- Produces: `struct Receipt: Codable, Equatable, Sendable { var file: URL; var sizeBytes: Int64; var streams: SelectedStreams; var quality: String?; var lengthChecked: Bool }`; `PersistedJob.receipt: Receipt?`
- Produces: `enum PublishMode: String, Codable { case exclusive, replace, newName }`; `FilePublisher.finalName(for target: URL, mode: PublishMode) -> URL` (numbering `Clip (2).mp4`); `FilePublisher.publish(_ file: URL, to final: URL, mode: PublishMode) throws`, throwing `PublishError.nameTaken`.
- Produces: `struct PublishRecord: Codable { var source: String; var finalName: String; var mode: PublishMode; var sizeBytes: Int64; var streams: SelectedStreams; var quality: String?; var lengthChecked: Bool; var takenName: String? }`, written as `publish.json`.

- [x] **Step 1:** Write publisher tests: exclusive refuses a taken name and leaves it; replace moves the old file to the Trash and, without a Trash, renames over it; newName numbers before the record is written; the placeholder path works when `renamex_np` is unsupported; subfolders are created.
- [x] **Step 2:** Write engine tests: rewrite `test_happyPath` so the fake runner writes the file and prints the reports; `test_exitZeroWithNoReportIsUnfinished`; `test_unplayableFileIsDeletedAndNotRetried`; `test_uncheckedFileIsKeptAndRestartOnlyChecksIt` (no second launch); `test_restartAfterUnplayableStartsEmpty`; `test_receiptSurvivesRestore`; `test_completedRowWithoutReceiptStaysSaved`; `test_historyIsWrittenBeforeQueueAndRestoreDeduplicates`; `test_folderStaysWhenTheReceiptWriteFails`.
- [x] **Step 3:** Write `DownloadMergeTests`: a local server serves a video stream and an audio stream; the real engine arguments and bundled tools, with no Homebrew on `PATH`, give one playable file for video, m4a and mp3. Run the suites. Expected: FAIL.
- [x] **Step 4:** Implement. `completeIfClean` verifies, renders the name, writes the record, publishes, then sets the receipt and `outputFiles = [receipt.file]`. Use `renamex_np` with `RENAME_EXCL`; fall back to `open(O_CREAT | O_EXCL)` then `rename`. Flush persistence and check it before deleting the folder. Delete `finalizedOutputFiles`, `outputFilesMatchingTitle`, `newestNonPartFiles`, `deletePartFiles`, `recordOutputPath`, `captureOutputPath` and `capturedOutputPaths`; `resolveOutputFiles` goes with its last caller in Task 8.
- [x] **Step 5:** `make fix` and the suites. Expected: PASS.

---

### Task 8: Crash recovery, and no gap-filling at launch

**Status:** Done

**Files:** Create `PublishRecovery.swift`. Modify `DownloadEngine.swift` (`restore`), `+Helpers.swift`. Test `EnginePersistenceWiringTests.swift`.

**Interfaces:**

- Consumes: `PublishRecord`, `FilePublisher`
- Produces: `PublishRecovery.recover(_ job: DownloadJob)`, called for every unfinished job before `evaluateSchedule()`.

- [x] **Step 1:** Write `test_crashAfterMoveRestoresAsSaved` (no launch on the fake runner), `test_crashBeforeMovePublishesAtLaunch`, `test_crashBeforeReplaceMoveDoesNotAcceptTheOldFile` (same size at the target), `test_restoreLeavesAMissingSavedFileSaved`. Run the suite. Expected: FAIL.
- [x] **Step 2:** Implement: source present means not moved. Remove `fillMissingOutput`, `fillMissingSize`, `scheduleQualityProbe`, `probeMissingQuality`, `recoveredMediaFile`, `resolveOutputFiles` and their tests; keep the completed-progress assignment.
- [x] **Step 3:** `make fix` and the suite. Expected: PASS.

---

### Task 9: Name clash and the waiting state

**Status:** Done

**Files:** Create `Sources/GrabberKit/App/NameChoosing.swift`, `Sources/App/Dialogs/NameClashDialog.swift`. Modify `JobSnapshot.swift`, `PersistedJob.swift`, `PersistedState`, `DownloadEngine+Launch.swift`, `+Mutations.swift`, `+State.swift`, `+Retry.swift`, `DownloadEngineProtocol.swift`, `Uninstall.swift`, `AppModelDialogs.swift`, `AppModelQueueFlow.swift`, `AppModelRowActions.swift`, `AppModelJobTransitions.swift`, the windowless alert, `TablePresentation.swift`, `RowStore.swift`, `RowStore+Filters.swift`, `RowStatusText.swift`, `JobState+Icon.swift`, `Theme/Icon.swift`. Test `DownloadEngineTests.swift`, `DialogWordingTests.swift`, `RowStoreTests.swift`, `AppModelTests.swift`.

**Interfaces:**

- Produces: `enum NameChoice: String, Codable, Sendable { case skip, replace, keepBoth }`; `struct PendingChoice: Codable, Equatable { var choice: NameChoice; var name: String }` on the job, never on `DownloadRequest`, cleared at publish and on Restart.
- Produces: `protocol NameChoosing: Sendable { func choose(_ request: NameClashRequest) async -> NameChoice?; func withdraw(_ id: UUID) }` (`nil` is "later").
- Produces: `JobState.awaitingNameChoice`; `RowAction.chooseName`; `JobSnapshot.nameClash: String?`; `DownloadEngineProtocol.resolveNameClash(_ id: UUID, _ choice: NameChoice) async`; `submit(..., nameChoice: NameChoice?)`.

- [x] **Step 1:** Write `test_takenNameAsksWhileDownloading`, `test_skipCancelsAndKeepsTheFile`, `test_replaceKeepsTheOldFileUntilVerified`, `test_keepBothWritesNumberedName`, `test_choiceIsNotReusedByRestart`, `test_duplicateCheckIgnoresTheChoice`, `test_unansweredClashWaitsWithoutASlot`, `test_waitingJobSurvivesRestoreAndDoesNotRedownload`, `test_samePlaylistSameTitleKeepsBoth`, `test_cancelledJobWithdrawsItsDialog`, `test_removingAWaitingJobAsksFirst`, `test_cancelAllLeavesAWaitingJob`, `test_waitingJobDoesNotOfferCancel`, `test_backgroundWaitingSendsOneNotification`, `test_nameClashDialogWording` (both messages with the file name, three buttons, Return = Keep both, Skip as text only), `test_waitingDeleteWording`, `test_batchRemoveWithAWaitingJobSaysItIsDeleted`, `test_uninstallWithAWaitingJobSaysItIsDeleted`, `test_dontAskAgainDoesNotHideTheWaitingWarning`, `test_longFileNameIsShortenedInTheMiddle`.
- [x] **Step 2:** Implement the spec's Name clash section. On `.selected`, render the final name and set `nameClash` if taken. The new state counts in Downloading, offers `[.chooseName, .remove, .openInBrowser, .showLog]`, is left out of Cancel all and Cancel selected, and reads `Needs a choice` with the remark `A file with this name is already here.` Make every `switch` over `JobState` explicit.

---

### Task 10: Mark existing files in the picker

**Status:** Done

**Files:** Modify `PlaylistPickerModel.swift`, `PlaylistPickerView.swift`, the picker's submit path. Test `PlaylistPickerModelTests.swift`.

**Interfaces:**

- Consumes: `NameChoice`, `FilenameTemplate.render`, `submit(..., nameChoice:)`
- Produces: `FilenameTemplate.isKnownFromListing(_ template: String) -> Bool` (only title, ext, height, format, language); `PlaylistPickerModel.filesHere: Set<Int>`; `filesHereChoice: NameChoice` (default `.keepBoth`).

- [x] **Step 1:** Write `test_marksVideosWhoseFileExists`, `test_formatNeedingUploaderMarksNothing`, `test_choiceAppliesOnlyToMarkedVideos`, `test_skipChoiceLeavesMarkedVideosOut`, `test_noControlWhenNothingCheckedIsMarked`.
- [x] **Step 2:** Implement as design-system §4.3. The folder look uses the chosen destination and runs off the main actor.

---

### Task 11: Keep and clear unfinished files

**Status:** Done

**Files:** Create `WorkFolderSweep.swift`. Modify `Preferences.swift`, `DownloadsPane.swift`, `DownloadEngine.swift`, `Persistence.swift`, uninstall effects. Test `WorkFolderSweepTests.swift`, `PreferencesTests.swift`, `DownloadEngineTests.swift`.

**Interfaces:**

- Consumes: `WorkFolderRegistry`
- Produces: `Preferences.unfinishedFileRetentionDays: Int` (0, 7, 15, 30, 90; default 30; 0 is Never); `WorkFolderSweep.run(jobs:registry:retentionDays:now:)`; `QueuePersisting.didLoadCleanly: Bool`.

- [x] **Step 1:** Write `test_failedFolderExpiresAfterRetention`, `test_neverKeepsForever`, `test_pausedQueuedAndWaitingFoldersAreKept`, `test_registeredFolderWithNoJobIsRemoved`, `test_unregisteredFolderIsNeverTouched`, `test_failedLoadDeletesNothing`, `test_unmountedVolumeIsLeft`, `test_cancelAndRemoveDeleteAfterTheRunEnds`, `test_uninstallRemovesRecordedFolders`, `test_resetReturnsThirtyDays`.
- [x] **Step 2:** Implement; sweep after restore and every 24 hours; log each deletion and each failure. Add the `Keep unfinished files` picker with `SkinnedPicker`.

---

### Task 12: Health check reports the media tools

**Status:** Done

**Files:** Modify `CanaryProbe.swift`, `MetadataProbe.swift`, `OnboardingInstaller.swift`, `DiagnosticsPaneModel.swift`, `PRIVACY.md`. Test `OnboardingInstallerTests.swift`, `DiagnosticsPaneTests.swift`, the test that reads `PRIVACY.md`.

**Interfaces:** Produces `MediaToolsReport.parse(_ stderr: String) -> (ffmpeg: Bool, ffprobe: Bool)` reading the `[debug] exe versions:` line; `MetadataProbing` gains a check call that adds `-v` and returns stderr with the result; `MetadataError.mediaToolsUnavailable`.

- [x] **Step 1:** Write `test_parsesVersionsAndNone`, `test_missingFfprobeIsOmittedFromTheLine`, `test_checkFailsWhenFfmpegIsNotFound`, `test_verboseOutputIsNotLogged`, and a `PRIVACY.md` assertion that the page read is no longer said to confirm downloading works.
- [x] **Step 2:** Implement. `-v` goes on the health check only.

---

### Task 13: Logs, documents, end-to-end and live tests

**Status:** Done, except that the opt-in live test was updated but not run

**Files:** Modify `LogEvent.swift`, `JobLog.swift`, `DownloadEngine+Launch.swift`, `docs/state-flow.md`, `docs/architecture.md`, `docs/copy-audit.md`, `docs/release-checklist.md`, the parent design's integrity and launch paragraphs, `scripts/e2e/`, `DownloadEngineLiveTests.swift`. Test `JobLogTests.swift`, `EngineDownloadLogTests.swift`.

- [x] **Step 1:** Write tests that the job header holds the ffmpeg version, redacted command and cookie source, and that verify, publish, name choice and sweep each log an event.
- [x] **Step 2:** Add the fields and events. Update the documents. Have `make e2e` run `DownloadMergeTests`. Point the live test at the bundled tools. The release checklist asks for one playable file with picture and sound and a 1080p YouTube playback.
- [x] **Step 3:** `make fix`, `make e2e`, then `make test`. Expected: PASS. Report every failure and skipped step.
