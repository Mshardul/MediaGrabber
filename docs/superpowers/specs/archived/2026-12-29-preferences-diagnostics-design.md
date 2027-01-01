# Preferences and Diagnostics — design

Rows: mg-090, mg-271, mg-319, mg-320, mg-322, mg-323, mg-324, mg-325, mg-341, mg-342.

## Intent

The Preferences panes and Diagnostics match [design-system](../../../design-system.md) §4.6, §4.7 and §4.9, and say only true things, for 0.1.0. The design system and mockups decide how each screen looks; this document decides how each part works.

## Goals

- Every pane in scope matches its designed rows, with no note or result line under a row.
- Diagnostics shows live state, keeps the last check across launches, and tells the user what it copies and shares.
- A changed download limit takes effect at once.

## Non-goals

- Sign-in pane (mg-321), Notifications group (mg-311), custom filename builder and validation (mg-267).
- Themed update window (mg-253), Tools warning for an available update (mg-245).
- About redesign (mg-220), Privacy dialog (mg-219); the Privacy pane stays until then.
- VPN detection.

## Constraints

- No new dependency.
- One main type per file, logic out of views, no `NSLock` in async code, no silent failure.
- New user-facing sentences go into [copy-audit.md](../../../copy-audit.md).

## Approaches

**Licence reading.** A long-text dialog, a page inside the Licenses pane, or a separate window. The dialog is chosen: the Privacy statement is already designed as the same card, so one component serves both. Browser links alone were rejected because they need a network, can drift from the shipped version, and the texts must ship anyway. The dialog keeps a **Project page** link.

**Available update.** Learn it from the update library, or show only **Check**. The library's delegate is chosen, because mg-245 and mg-253 need the same answer.

**Listing shared files.** A dialog or a list inside the pane. The dialog is chosen: it is a question that needs an answer.

**VPN.** Online/Offline only, or guessing from network interfaces. macOS creates similar interfaces for its own services, so a guess can be false.

## Design

### Download limit (mg-341, mg-319)

The engine gets one entry point for a changed limit: it updates the rate limiter's ceiling, runs the scheduler and emits a snapshot. The stepper and **Reset settings** both call it. Running downloads are never stopped by a lower limit.

When the new limit is below the running count, a timed Warning alert says `<count> still running; the new limit applies as they finish.` A new one replaces the previous one. The line under the stepper and its view go.

### Downloads pane (mg-319, mg-090)

The folder button loses its chevron, and rows follow the designed groups Downloading, Format and After downloading.

After downloading has three rows: **Open on double-click** (Off), **Video player** and **Audio player**. Each picker lists the apps macOS offers for video or audio, starting at **Default app**, which is stored as no value. All three are cleared by **Reset settings**.

With the switch on, double-clicking a finished video row opens its saved file in the chosen player for its media type. A missing file shows the existing **File moved** notice. A chosen player that is gone opens the file in the default app and raises an alert saying so. With the switch off, double-click does nothing. Playlist headers and unfinished rows ignore it. **Show in Finder** is unchanged.

### Network pane (mg-320)

**Limit download speed** is an On/Off setting stored apart from the number, so turning it off keeps the number. A saved non-zero limit reads as On. With no saved number the field shows 2000 and is disabled. The field accepts whole numbers from 1 to 100000. The engine reads one effective value: the number when On, none when Off.

A proxy is checked for form only, when the field is left or submitted. It is valid with a scheme (`http`, `https`, `socks4`, `socks5`, `socks5h`) and a host, or with a host and a port. A port is 1 to 65535. Blank means no proxy. A bad value in either field marks it, raises an alert saying why, and leaves the saved value unchanged.

### Updates pane (mg-324)

The app-updating protocol reports the version found, through the library's delegate. With automatic checks on, the app also asks for update information at launch, without showing a window. With none found the row reads the current version with **Check**; with one found it reads `current → new` with **Update**. Both buttons open the library's standard window. A failed silent check is logged and leaves the row unchanged. Where the app cannot replace itself, the button is disabled and the existing explanation is the group line. The automatic-check row sits in its own group.

### Appearance, Licenses and Advanced (mg-325)

Appearance and Advanced are brought to their designed rows. The swatch outline is 2pt `--accent` at 2pt offset.

The licence list includes MediaGrabber, whose [LICENSE](../../../../LICENSE) is copied into the bundle at build time. Each entry has a licence name, a bundled text and a project page. **Read** opens a long-text dialog that stays responsive for the longest text (about 2,700 lines). A missing text is logged and shown as a Warning notice. A test checks that every entry has a bundled text.

### Diagnostics (mg-322, mg-271)

The pane has the four designed groups and **Run check** in its header. The Logs pane and its rail item go; anything that opened it opens Diagnostics.

One type builds all the facts, and both the rows and the copied report read from it. Health rows use the same inputs as the health chips, so the two cannot disagree.

| Row | Value |
| --- | --- |
| MediaGrabber | app version |
| Last check | result and time, or Not checked yet |
| Downloader, Media tools | Working or Not found |
| YouTube check | Running, Restarting, Not running or Missing |
| Browser sign-in | Not used; otherwise the browser with readable or not readable where that is known, or not installed |
| Connection | Online or Offline |
| Slowdowns | None, or the slowed sites |
| Helper port | the running helper's address, or none |
| Client order | the order in use |
| Detected client | the client of the most recent link check, or none yet |

Rows fill when the pane opens and follow later changes. **Report a problem** opens `issues/new?template=problem-report.yml` on the project's repository. About's Diagnostics row is replaced by **Report a problem**, which opens this pane.

### Check, copy and share (mg-323, mg-342)

**Run check** probes the tools again, then builds the link probe for that run from the path it finds, with the app log writer, so a failed test run is logged and redacted like other link checks. It refreshes every row.

The result and time of the latest check are saved, whether it came from **Run check** or onboarding. **Reset settings** keeps them. [PRIVACY.md](../../../../PRIVACY.md) says they are saved.

**Copy report** raises a confirming alert. **Share diagnostic bundle** builds the entries, shows _Share these files?_ with each name and size, and shares only on **Share**. The zip carries the real time each entry was made. A check never run reads Not checked yet in the report too.

## Tests and verification

Each behaviour above has a unit test on its model or policy type. Screenshot scenes cover each pane, the licence dialog, the share dialog and both update states. `make fix` and `make test` run once, after all rows are built.

## Left to the builder

Type and file names, the order of small edits within a row, and how the long-text view is implemented.
