# Download flow — design

Date: 29 December 2026. Source findings: `audit/report/2026-12-29-download-flow-review.md`. Plan: `docs/superpowers/plans/2026-12-29-download-flow.md`.

This spec is the finished download flow: from Grab to a row that says Saved, including file naming, name clashes, stopping, crash recovery, cleanup, health checks, logs and the tests that vouch for it.

## Shape

yt-dlp works only in the job's own working folder, under a fixed short name. The app verifies the result there, names it, moves it into the user's folder and records what it did.

1. **Download.** yt-dlp writes every file into the working folder and reports what it selected. It never writes into, or looks at, the user's folder.
2. **Verify.** The finished file is compared with that selection.
3. **Publish.** The app renders the file name and moves the file into the destination. Name clashes are decided here.
4. **Record.** A receipt on the job holds the final path, size, selected streams, resolution and whether the length was checked. A job is Saved when it has a receipt.

No step adds a network request. Each download runs yt-dlp once and ffprobe once, as today.

## Decisions

1. A download whose file cannot be checked because ffprobe cannot run or cannot read it is Failed, with its own sentence, and the file is kept.
2. When the site gives no duration, the streams are checked, the job is Saved, and its log says the length was not checked.
3. The app names the finished file. yt-dlp is not given the filename format.
4. An existing finished name asks Skip, Replace, or Keep both. The question is asked while the download runs.
5. A playlist's existing files are marked in the picker when their names can be known there, with one choice for all of them.
6. Video prefers H.264 among the tallest resolution allowed.
7. A failed job keeps its working files for 30 days. Preferences offers 7, 15, 30, 90 days or Never.
8. A failed verification is never retried automatically.
9. A finished file that is later moved or deleted leaves the job Saved. Completed rows are not rechecked at launch.
10. The health check reads an archive.org page with `-v` and fails when yt-dlp reports no ffmpeg or ffprobe.
11. Remove keeps the finished download and deletes the row, the job log and the working files.

## Guarantees

1. Every yt-dlp launch goes through one place that supplies the bundled tools and ignores outside settings and plugins.
2. Saved means that this job produced the file and it held the selected streams when it was delivered.
3. The final path is the one the app published to, never a guess.
4. Each job has its own working folder. The app deletes only folders it created and recorded.
5. No name clash overwrites a file the user did not choose to replace.
6. A finished download is never thrown away because a check could not run.
7. A local failure has its own true message, and is retried only when that can help.
8. The release tests run the app's own arguments and check one playable file for video, m4a and mp3.

## Launching yt-dlp

One builder supplies every yt-dlp launch: download, link check, playlist check, onboarding, Diagnostics and the sign-in test. Every launch passes `--ignore-config`, `--no-plugin-dirs` before any bundled `--plugin-dirs`, and `--ffmpeg-location` with the bundled path from `ManagedTools`.

A download runs with the job's working folder as its working directory, `-o download.%(ext)s` and no `-P`, so no user folder or format is ever read as a template. It also passes `--no-quiet` and these printed reports:

- before the download: title, uploader, upload date, id, extractor, duration, video codec and audio codec;
- when post-processing starts;
- after the last move: the finished file's path.

`--no-warnings` is not passed to downloads. Warnings reach the job log and never decide the result: only `ERROR:` lines are classified, apart from the network signature on an `Unable to download` line.

A downloader that is missing or not executable is detected before the watchdog starts it, and halts the queue as today.

## Video selection

`-f 'bv*[height<=H]+ba/b[height<=H]' -S 'res,vcodec:h264,acodec:m4a'`, with the language filter as today. A height without H.264 takes that height in another codec, never a lower H.264. Best quality drops the height rule and keeps the same sort.

## File names

The app renders the filename format with the fields reported before the download: title, id, uploader, upload date and extractor. Height, format and language are the choice the user made, as the preview shows them. The extension is the produced file's. The preview, the picker and publishing use this one renderer.

- Only these fields are accepted in a format. A stored format with any other is logged and replaced by `%(title)s.%(ext)s`.
- Symbols a name cannot hold get the look-alikes used today. A leading dot becomes `_`. A title that leaves nothing becomes the id.
- Each path part is cut, on a character boundary, to 240 UTF-16 units including extension, which leaves room for ` (999)`.
- A missing field reads `NA`, as today.

## Working folder

On the volume that holds Application Support, a job's folder is `~/Library/Application Support/MediaGrabber/Working/<job-id>/`, excluded from backups. For a destination on another volume it is `<destination>/.MediaGrabber/<job-id>/`. Publishing is therefore always a rename on one volume.

The app records every folder it creates in its own registry, `workfolders.json`. Cleanup and uninstall delete only folders listed there, so another Mac's folders in a shared destination are never touched, and a job that has left history can still be cleaned up.

A destination that is not there, such as an unplugged drive, fails the job before anything is created.

| Event | Working files |
| --- | --- |
| Pause, network wait, waiting for a name choice | kept |
| Success, Cancel, Remove | deleted after the job's processes have exited |
| Failure | kept until the retention period ends, counted from the last attempt |
| Uninstall | every recorded folder deleted |

A sweep runs after restore and once a day. It deletes expired folders and recorded folders that belong to no job, and logs each. It deletes nothing when the queue, history or registry failed to load. A folder on a volume that is not mounted is left.

Restart after an unplayable file starts from an empty folder. Before any other relaunch, a converted audio file that still has its source beside it is deleted, because an interrupted conversion looks finished.

## Stopping and finishing

Each download runs in its own process group under the watchdog, and stopping it signals the group, so ffmpeg stops with yt-dlp. A new run of a job starts only after the previous one has exited.

A job is **finishing** from the first post-processing report until it is published or fails. A finishing job is not parked for a lost network or evicted by Force start, and cannot be paused. Cancel stops it and deletes its files, until the move has begun.

## Verification

Exit 0 is necessary and not sufficient.

- yt-dlp reported a finished path inside the working folder, and the file exists.
- ffprobe read it. Cover pictures do not count as video.
- Each stream the selection named is present. A selection that says a stream is absent does not require it; a codec the site did not report is not the same as absent.
- A video request whose selection names no codecs has a video stream.
- An audio request has an audio stream in the asked format.
- When the duration is known, the file is not materially short.

`has already been downloaded` can only refer to this job's own folder, and the file is verified like any other.

| Result | The file | Restart |
| --- | --- | --- |
| Passes | published | — |
| Unplayable, short or rejected by ffprobe | deleted | downloads again |
| Cannot be checked (ffprobe could not run) | kept | checks the kept file, without downloading |

## Publishing

Before moving, the app writes one record into the working folder: source file, final name, choice made, size, streams, resolution, whether the length was checked, and the taken name if the job is waiting. The same record serves a waiting job and crash recovery.

The app moves the file with an exclusive rename, so it cannot overwrite a file that appeared meanwhile. On a volume without that operation it first creates the name exclusively, then renames over its own placeholder. Subfolders named by the filename format are created.

After a crash, launch reads the record before any job is scheduled. The source is tested first: if it is still in the working folder it has not been moved, and is published or left waiting as the record says. Only when the source is gone does a file at the final name with the recorded size complete the job.

The receipt is written to disk, and that write checked, before the folder is deleted. History is written before the queue, and a job found in both on restore is kept once.

## Name clash

When the selection is reported, the app renders the name and looks in the destination. If it is taken it asks, and the download carries on.

- Title: `A file with this name is already here`
- Message: `Replace moves “<file name>” to the Trash.` On a drive without a Trash: `Replace deletes “<file name>”.`
- Buttons: Skip · Replace · Keep both. Skip is a text-only button on the left.

A file name too long for the message's one line is shortened in the middle, keeping its start and its extension.

Skip cancels the job. Replace removes the old file only after the new one is verified. Keep both adds ` (2)`, ` (3)` and so on before the extension. Return chooses Keep both. Esc leaves the question for later.

The choice belongs to this run of the job and to the name it was asked about. It is not part of the request, so it never affects duplicate detection, Restart or a later name. A name taken by another video of the same playlist is numbered without asking, so neither is lost.

The dialog is withdrawn when its job is cancelled, removed or fails. One dialog shows at a time.

A job with no answer when its download is verified, including one that meets a new clash at publish, becomes **waiting for a name choice**. It is saved across launches, holds no download slot, sits in Downloading, and offers Choose, Remove, Open and Log. It never starts the download again. When a job starts waiting while the app is in the background, a notification says `A download needs a choice`. A playlist's saved summary waits for it.

### Complete downloads

Cancel stops work. A complete download that is not yet in the user's folder is discarded only by an action that means getting rid of it, and that action says so. Skip, Remove and Uninstall are those actions.

- Cancel is not offered on a waiting job, and Cancel all and Cancel selected leave it alone.
- Skip discards it with no second question.
- Removing one waiting job always asks. Title `Delete this download?`, message `You'll lose this new video. It still needs a name.`, buttons Keep · Delete.
- Removing several, when any is waiting, shows the one batch dialog with the message `You'll lose 1 new video that still needs a name.`
- Uninstall, when any job is waiting, shows that same message.
- `Don't ask again` never hides these warnings.
- Quit and the retention sweep keep waiting jobs.

### Playlists

The picker knows each video's title but not its uploader or date. When the filename format needs only title, extension, height, format or language, it marks each video whose file is already in the destination **File here**, with a local folder look and no network request. When any checked video is marked, one control sets all of them: Keep both (default), Replace, or Skip. A format that needs other fields marks nothing, and clashes are asked during download.

## Failures

New classes, none retried automatically:

| Class | Sentence |
| --- | --- |
| `mediaToolsUnavailable` | MediaGrabber's media tools couldn't be used. Reinstall MediaGrabber, then try again. |
| `unfinishedFile` | The download didn't finish as one playable file. Try again. |
| `fileCheckFailed` | The saved file couldn't be checked. Try again. |
| `nameTooLong` | The file name is too long for this folder. Choose a shorter file name format, then try again. |
| `destinationUnavailable` | The download folder isn't available. Reconnect its drive, then try again. |

Post-processing errors map to `unfinishedFile` or `mediaToolsUnavailable`, never `.unknown`. `Unable to rename file` is not a folder-permission failure. `--abort-on-error` on a reused link check must not turn a local tool failure into `formatsMissing`.

## Preferences

Downloads → Downloading gains **Keep unfinished files**, a dropdown: 7 days, 15 days, 30 days (default), 90 days, Never. It is stored as a number of days, with 0 for Never. Reset settings returns it to 30.

## Saved rows

A completed job stores its receipt, and its log says when the length was not checked. A completed job saved without a receipt stays Saved. Launch does not guess output files, sizes or resolutions for completed rows.

## Logs and privacy

Every launch, exit, published path, verification result, name choice and cleanup is logged with job id, time and cause. The job-log header holds the redacted command, yt-dlp version, ffmpeg version, cookie source, player client and time. The verbose output of the health check is parsed and never logged as it is, because it can carry a proxy password. Redaction stays as `PRIVACY.md` states. `PRIVACY.md` says what the health check does and where working files are kept.

## Documents

`docs/state-flow.md`, `docs/job-status-and-actions.md`, `docs/architecture.md`, the parent design, `docs/copy-audit.md`, `docs/design-system.md`, `docs/release-checklist.md` and `PRIVACY.md` change with this flow.

## Approaches

Letting yt-dlp name and deliver the file was the smaller change. It overwrites a file that appears during a download, reports an existing file as the result, fails on long names, and forces the app to predict yt-dlp's naming rules. Downloading separate streams and merging in the app would rebuild what yt-dlp already does.

## Tests

Unit tests stay offline. A local fixture serves two separate streams, and the engine merges them with the bundled tools and a `PATH` without Homebrew, for video, m4a and mp3, running the app's own arguments. The bundled ffmpeg has no `libx264`, so fixtures use `mpeg4` or `h264_videotoolbox`. Engine tests cover a missing stream, an unreadable file, an unknown duration, a taken name for each choice, two jobs with one title, a crash before and after the move with Replace, a sweep after a failed load and the longest name. The process test checks that a child of the download process dies with it and that the watchdog writes nothing to stderr. `test_happyPath` writes a real file. The live test uses the bundled tools. The release checklist plays a saved 1080p YouTube file.
