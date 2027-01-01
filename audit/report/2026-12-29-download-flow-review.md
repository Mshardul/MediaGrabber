# Download flow review

Date: 29 December 2026. Scope: everything between pressing Grab and a row that says Saved, including restart, restore, the checks that vouch for the flow, and its tests.

## Summary

The download flow can say **Saved** when the user does not have the file they asked for. This happens in two separate ways:

- yt-dlp cannot find the bundled ffmpeg, so picture and sound stay in two files.
- A file with the same name already exists, so nothing is downloaded.

Audio downloads fail outright for the first reason. Fixing only the ffmpeg path leaves the second way open, and leaves the app unable to notice either.

Five causes sit behind the findings:

1. yt-dlp runs without everything it needs, and with settings the app does not control.
2. Exit code 0 is taken as proof of a finished file.
3. The app guesses which file a download produced, and downloads with the same name share files.
4. Local failures are described and retried as if the site or the network caused them.
5. No check or test performs a merge.

## How this was checked

**Tested** means it was run with the pinned yt-dlp version (2026.12.12), the bundled ffmpeg, the app's format flags, a GUI-style `PATH` and clips served locally. The Python package of yt-dlp was used in place of the standalone binary. **Read** means it was established from the code only.

Not checked: a real YouTube or Zoom download, and the logs of an affected job.

Severity: severe, high, medium, low.

## 1. Running yt-dlp

### 1.1 yt-dlp is never told where ffmpeg is — severe, tested

`YtDlpArguments.build` passes no `--ffmpeg-location`, and `EngineDependencies` carries `ffprobeURL` and `nodeURL` but no ffmpeg. yt-dlp then searches only `PATH`, which for an app opened from Finder does not include the bundle. It does not look beside its own executable.

- **Video:** two files are left (`Clip.f616.mp4`, `Clip.f140.m4a`), exit code 0, no message.
- **Audio, m4a and mp3:** exit code 1 with "ffmpeg not found". Even m4a to m4a fails.

This breaks the rule in `docs/architecture.md` that every tool resolves through `ManagedTools` with no `PATH` lookup.

### 1.2 A wrong ffmpeg location is accepted silently — high, tested

With a path that does not exist, yt-dlp still exits 0 and leaves two files. Passing the location is therefore necessary but does not prove that a merge happened.

### 1.3 The user's own yt-dlp settings change the app's downloads — high, tested

Neither downloads nor link checks pass `--ignore-config`. With `-x` and `--audio-format mp3` in `~/.config/yt-dlp/config`, a video download produced only an mp3, with exit code 0. Anyone who also uses yt-dlp in Terminal can be affected.

### 1.4 Link checks have no ffmpeg location either — low, read

`MetadataProbe` and `CanaryProbe` do not pass it. The app uses nothing from a link check that depends on ffmpeg, so the effect is a misleading warning in the log. One shared way to launch yt-dlp would cover this and 1.3.

## 2. Deciding that a download succeeded

### 2.1 Exit code 0 is enough for Saved — severe, tested and read

`completeIfClean` completes a job unless the integrity check returned `.failed`. No output file is required: a missing file gives no verdict, and no verdict counts as success. The row, the Done filter, the "saved" alert, the playlist count and the duplicate prompt all then repeat the false result.

### 2.2 An existing file with the same name counts as a new download — severe, tested

yt-dlp prints "has already been downloaded" and exits 0 when the final name exists. The app does not recognise that line and marks the job Saved. Affected:

- Two different videos with the same title. The second is never downloaded.
- The same video at another quality.
- **Download again**, which submits the same request and gets the old file back.
- Playlists with repeated titles, where nothing warns the user.

For a single link the only hint is the small "Already in this folder" text before Grab.

### 2.3 The file is not compared with what was asked for — high, read

`IntegrityCheck` looks only at duration. It does not notice a video download with no picture, or one that lost its sound.

The rule cannot be "every video needs sound". A silent clip downloads correctly as one stream (tested), so the check has to compare against the streams yt-dlp selected.

### 2.4 A check that could not run counts as passed, and is not logged — medium, read

A missing ffprobe, a failed ffprobe and an unknown duration all give `.skipped`, which completes the job. No log event records it, which breaks the rule against silent failure. The parent design says an unplayable file must fail; the archived Phase 4 spec says a broken check never fails a download. See Decisions.

### 2.5 Rows already saved wrongly stay wrong — medium, read

Restored rows are not checked again. A row affected by 1.1 keeps saying Saved and keeps pointing at the audio part, even after the cause is fixed.

## 3. Output files

### 3.1 The last file named in the output is taken as the result — high, tested and read

`finalizedOutputFiles` keeps the last captured path that exists. After a skipped merge that is the audio part, so Reveal, double-click and the row's size all use the wrong file, and the integrity check examines the wrong file.

yt-dlp can report the final path itself. `--no-quiet --print after_move:…` printed exactly the finished file and left the rest of the output unchanged (tested).

### 3.2 The fallback search can pick an unrelated file — high, read

When no path was captured, `outputFilesMatchingTitle` takes every file whose name starts with the title, so "Clip" also matches "Clip 2.mp4". If that finds nothing, `newestNonPartFiles` takes the newest file in the folder, whatever it is. Reveal can then show something the app did not download.

### 3.3 Downloads with the same name share their working files — high, tested

Two different videos with the same title, downloaded in parallel, wrote to the same part files and **both failed**.

Leftover streams are also reused by name. A later video with the same title and format numbers could therefore be merged with another video's picture or sound. That last step follows from the tested reuse; it was not reproduced itself.

### 3.4 Cleanup misses most leftovers — medium, tested and read

`deletePartFiles` removes only `<title>.*.part`:

- Finished streams (`.f616.mp4`), `.ytdl` files and fragment files stay.
- yt-dlp replaces characters such as `/ : ? "` with look-alikes, but `titleStem` only drops `/` and control characters, so those titles never match. `FilenameTemplate` already has the correct replacement.
- Name templates that do not start with the title never match, including the built-in "Date – title".

### 3.5 The predicted file name can be wrong — low, read

The link card always predicts `.mp4` for video. The container setting applies only to merges, so a site that offers a single webm file saves a webm. The "Already in this folder" hint then checks the wrong name.

### 3.6 Paths from earlier attempts are kept — low, read

`capturedOutputPaths` is never cleared on a retry or Restart, so an old path can still be considered.

## 4. Failures and what the user is told

### 4.1 Local processing failures are treated as unknown — high, tested and read

A missing ffmpeg, or a merge that fails on a damaged stream, reaches the app as "ERROR: Postprocessing: …". No signature matches, so it becomes `.unknown`, is retried up to five times with growing waits, and ends as "Something went wrong for an unknown reason." Retrying cannot fix a missing tool.

### 4.2 Two causes wrongly blame the download folder — medium, tested and read

A name that is too long gives "unable to open for writing: File name too long". Clashing downloads give "Unable to rename file". Both match the `.permissionDenied` signatures, so the user reads "The download folder isn't writable", which is false. The app sets no limit on name length.

### 4.3 There is no true message for an unfinished file — medium, read

The nearest class, `.incomplete`, says "The download kept ending early. Check your connection". That would be false for a missing merge. It is also retried automatically, which would download everything again for no gain. No error class covers "the media tools could not be used".

### 4.4 The first Zoom attempt behaves differently — medium, tested in part

Reusing the link check's data adds `--abort-on-error`. In a local test without ffmpeg, that attempt failed and its last error was "Requested format is not available", which the app shows as "The quality you picked isn't available". Whether Zoom recordings need a merge was not checked.

### 4.5 Downloads hide yt-dlp's warnings — low, tested

`--no-warnings` removed the only line that explained the skipped merge, so the job log shows nothing wrong. Warnings belong in the log. They should not decide the result.

## 5. Starting and stopping

### 5.1 A new run can start before the old one has stopped — medium, read

Resume, and a restart after a network loss or a Force start eviction, launch a new process without waiting for the cancelled one to exit. Both can briefly write the same part files. The app ignores the old run's result but does not wait for it.

### 5.2 Downloads are not stopped if the app crashes — low, read

The YouTube helper is started with a watchdog that ends it with the app; downloads are not. A merge still running after a crash could overlap with the restored job.

## 6. Checks, logs and documents

### 6.1 The app's health checks cannot detect this — high, read

- The first-run check and Diagnostics → **Run check** only read a page on archive.org. Neither downloads nor merges.
- **Run check** ignores the ffmpeg result, so it can pass with ffmpeg missing.
- "Media tools: Working" proves that the app can run ffmpeg, not that yt-dlp can use it.

### 6.2 The privacy statement claims too much — medium, read

`PRIVACY.md` says these checks "confirm downloading works". They only confirm that a page can be read.

### 6.3 The job log is missing facts its spec requires — medium, read

The header has no ffmpeg version, redacted command or cookie source, all of which the parent design lists.

### 6.4 The logged command is not always the one that ran — low, read

When link-check data is reused, the log shows the plain link and leaves out `--load-info-json`, `--abort-on-error` and the changed wait.

### 6.5 Documents describe the weak success rule — medium, read

`docs/state-flow.md` and `docs/job-status-and-actions.md` define completed as exit 0. Both must change with 2.1.

## 7. Tests

### 7.1 No automated test performs a merge — high, read

`make e2e` downloads one file that already holds picture and sound, and tests audio by calling ffmpeg directly. It never uses the app's own flags. A two-stream clip on the existing local fixture server would cover video, m4a and mp3 without the internet.

### 7.2 Engine tests accept a download with no file — high, read

`test_happyPath` expects `.completed` after exit 0 with nothing written. Under the coding standards this is a test to correct once the intended rule is agreed.

### 7.3 Missing unit coverage — medium, read

Nothing tests the ffmpeg location, ignored user settings, a video with a missing stream, leftover streams, an existing file with the same name, two jobs with the same name, or long names.

### 7.4 The live test avoids the bundled tools — medium, read

`DownloadEngineLiveTests` uses Homebrew's yt-dlp and a single-file source, so it cannot find these faults.

### 7.5 The release checklist stops too early — medium, read

It asks that a YouTube download starts, not that it ends as one file that plays with picture and sound.

## 8. Playback

### 8.1 Saved videos may not play in the default player — medium, read, needs a real check

The selector prefers mp4 but not a codec, and yt-dlp ranks AV1 above H.264 at the same resolution. A 1080p YouTube grab can therefore be AV1 inside an mp4, which some Macs may not play in QuickTime. The app says nothing about this.

## What the finished flow must guarantee

1. Every yt-dlp launch goes through one place that supplies the bundled tools and ignores outside settings.
2. Saved means that this job produced the file, the file exists, and it holds the streams that were selected.
3. The final path comes from yt-dlp, never from a guess.
4. Each job has its own working files, and removes only its own.
5. A name clash never loses a download or returns another video's file.
6. A local failure has its own true message, and is retried only when that can help.
7. The release test runs the app's own command and checks one playable file for video, m4a and mp3.

## Decisions needed before planning

1. **A check that could not run:** fail the download, or save it and log the reason?
2. **A name that already exists:** add a number to the new file, replace the old file, or ask?
3. **Rows already saved wrongly:** detect and correct them on launch, or leave them?
4. **Codec:** prefer H.264 where it exists, or keep the current choice?
5. **Health checks:** make them test a real local merge, or only correct what they claim?
