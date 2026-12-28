# Health chips, issue dialogs, alerts and one dialog card

Tickets: mg-210, mg-244, mg-257, mg-015, mg-217, mg-243.

## Intent

A user can see at a glance whether anything is wrong, open it, read what is wrong in plain words and fix it from there. Every dialog looks and behaves the same, and every one-off message arrives as the same kind of alert.

The design system holds the look and the wording (§3.5, §3.7, §4.1, §4.4, §4.9) and wins over this document.

## Goals

- Four health chips, always visible, each showing its most severe level.
- A centred dialog per chip listing its problems with their actions.
- Alerts at the bottom right, timed or closed by hand.
- One card for confirmation, notice, passcode and chip dialogs.
- No YouTube check setup anywhere.

## Non-goals

- The bottom banner stays, unchanged. Removing it and raising alerts for new and cleared problems is mg-216.
- The Notifications pane (mg-312), alerts for failed downloads (mg-310), native notifications (mg-311).
- Disk and folder checks (mg-246), sign-in problems (mg-307), app update warning (mg-245), failed saves with Try again (mg-329).
- The damaged-copy onboarding screen (mg-258). A missing downloader or main media tool still sends the user to onboarding, so the Blocked form of the damaged issue is built and tested but not yet reachable in the running app.
- Window layouts other than the dialog card's own three widths (mg-292).

## Approaches

| Approach | Trade-off |
| --- | --- |
| **One derived list** (chosen): a pure builder turns current state into every current problem | A rebuilt list cannot go stale and is tested without the app. Every input must reach the builder. |
| The download engine owns the list | Would pull browser, install-location and save state into the download code, for a headless use that is not planned. |
| Each subsystem adds and removes entries in a registry | Easy to extend, but a missed removal leaves a problem on screen that is no longer true. |

## The health core

Lives in `GrabberKit`, with no UI.

- **`HealthInputs`** — one value holding the last known state: online, per-site rate states, YouTube check status, tool check result, whether the app can replace itself, whether the download list can be saved.
- **`HealthIssue`** — identity, category (Connection, Sign-in, Tools, Storage), level (Blocked, Problem, Warning), title, sentence, optional action, optional countdown end. Healthy is the absence of issues.
- **Identity** — names the problem and its subject, for example "site paused: YouTube". Chips, dialog rows, busy buttons and alerts refer to it. It stays the same while the problem lasts, however its wording changes.
- **Actions** — named cases, not closures: check connection, retry site, restart YouTube check, download again, move to Applications, show file.
- **Builder** — a pure function from `HealthInputs` to a list of issues. It never checks anything itself. Anything slow is probed elsewhere and handed in as its last result.
- **Tracker** — holds when each identity first appeared, orders issues by severity then newest first, and reports which identities are new and which cleared. mg-216 and mg-311 consume that report.

Each later check adds one field to the inputs and one rule to the builder.

### Issues built now

| Chip | Issue | Level | Action |
| --- | --- | --- | --- |
| Connection | Offline | Blocked | Check again |
| Connection | A site is paused | Blocked | Retry now |
| Connection | A site is cooling down | Warning | none |
| Connection | A site's downloads run one at a time | Warning | none |
| Tools | This copy is damaged | Blocked or Problem | Download again |
| Tools | YouTube check stopped | Problem | Restart |
| Tools | YouTube check restarting | Warning | none |
| Tools | Can't update itself here | Warning | Move to Applications |
| Storage | The download list isn't being saved | Problem | Show file |

- A damaged copy is one issue however many parts are missing, with the wording of design system §4.1. Blocked when the downloader or main media tool is missing, otherwise Problem. The missing YouTube check counts as a missing part.
- **Download again** opens the latest release page.
- **Check again** asks the network monitor for the current path and applies it.
- **Retry now** resets that one site. There is no "Retry all": each paused site is its own issue.
- The Storage issue is the existing case where an unreadable list could not be copied, so changes to the list are not saved until the app is reopened. It offers Show file, not Try again, because trying again cannot work.

## Chips (mg-244, mg-210)

- Four chips in the order Connection, Sign-in, Tools, Storage, each with its category icon and the level mark of its most severe issue.
- Each level differs in shape and colour, using the bundled level icons and their own colour tokens in all six palettes.
- Until the first queue snapshot and tool check have arrived, a chip shows a neutral busy state and cannot be pressed, so it never claims health it has not checked.
- A chip is busy while an action on any of its issues runs.
- Sign-in has no issues yet and reads as healthy.

## Issues dialog (mg-243)

- The shared card with the category name as title, the worst level mark in the header, a close button and no button row. Esc also closes it.
- Each issue has its level mark, title, sentence and its action under the text, right-aligned. Main button for Blocked and Problem, standard for Warning.
- With nothing to list it says "No problems found."
- The list follows the live issues while open. A cooldown counts down.
- While an action runs, its button and the chip are busy and cannot be pressed again.
- A failed action raises an alert with the reason, and the issue stays listed.

## Dialog card (mg-015)

- One card view: header (type icon or level mark, title, close button for chip dialogs), body, button row, split by hairlines. Width 420, 460 or 520pt by window width.
- Each confirmation request carries a type: error, warning or info. Destructive requests are error.
- The passcode sheet becomes this card.
- Every title, message and button follows the §4.9 table. Quit has one message that is true in every halt state. Remove states the count.
- A question asked with no window open still uses the system alert.

Two dialogs are added to the §4.9 table:

| Dialog | Type | Title | Message | Buttons (filled last) |
| --- | --- | --- | --- | --- |
| Save failed before quit | warning | Couldn't save before quitting | Quitting now loses your latest changes. | Cancel · Quit anyway |
| Share failed | warning | Couldn't share the diagnostics | The file to share couldn't be created. Use Copy report instead. | OK |

The first keeps each failure's own sentence in a Details disclosure.

## Alerts (mg-217)

- The toast centre becomes an alert centre that keeps every alert until it is closed or times out. The popup shows the newest three. An untimed alert pushed out by newer ones returns when a slot frees, and a timed alert's four seconds start when it is shown.
- Each alert has a level mark, its text (one line when timed, wrapped in full when it stays), an optional action under it and a close button. 360pt wide, newest on top, sliding in from the right, static under Reduce Motion.
- VoiceOver announces each new alert once.
- A playlist raises one "_Playlist_: _N_ videos saved" alert with Reveal when it finishes, not one per video.

| Existing message | Level mark | Stays |
| --- | --- | --- |
| Download saved | Healthy | timed |
| A change could not be saved | Problem | untimed |
| Unreadable download list | Problem | untimed |
| An action on a row was refused | Warning | timed |
| A chip action failed | Problem | timed; untimed when it has a button |

## Removing setup (mg-257)

- Delete the setup sheet and its controller, the installer, the onboarding YouTube check step, the Home suggestion and its dismissal preference, every "Set up" action and their screenshot scenes.
- A failed YouTube link check still offers Restart when the check has stopped.
- Every sentence that tells the user to set something up is reworded.
- Missing check files surface as the damaged-copy issue.

## Errors

A failed action says why in an alert. A probe that fails is logged and leaves the last known result in place.

## Testing

- Builder: each row of the issue table, combinations, and the empty case.
- Tracker: ordering, new and cleared identities, identity stable across wording changes.
- Cooldown and site wording for any mix of paused and cooling sites.
- Each dialog action: success, failure, and no second press while running.
- Each dialog's title, message and buttons.
- Alert centre: three shown, the return of a pushed-out alert, timing from first show, one announcement each, a large playlist raising one summary.
- Screenshot scenes for each chip dialog state, the alerts and each dialog.

## Build order

mg-210, mg-244, mg-257, mg-015, mg-217, mg-243.
