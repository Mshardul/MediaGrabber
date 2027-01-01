# Mockup refresh: decisions

Visual rules are also written into `docs/design-system.md` as each screen is settled. Base plan: `docs/superpowers/plans/2026-10-22-media-grabber-mockups-rebuild.md`; where the two differ, this file applies.

## Goal

- Mockups show the finished app, taking the best of current screenshots, tickets and old mockups.
- Gaps become tickets: bugs, improvements, features.

## Sources

- `docs/design-system.md` holds design decisions; mockups are its HTML form. On a mismatch the mockup is wrong.
- The old plan's decisions stand unless listed here or under Stale.
- Screenshots: `screenshots/1795823477/` (full run, both themes). Earlier runs were deleted.

## Mockup build

- Large areas (Home, Table) are split into topic pages with a second menu row. Home: Grab view, After a check, Problems. Table: Rows, Actions and reasons, Sort and filter, Empty views. Table screens are drawn only under Table, apart from the dragged link under Home's Grab view.
- An Icons page says coming soon; it and the final icon choices wait for the icon work. Today's mockup icons are placeholders.
- `docs/mockups/screens.html` is the front page: it links to every screen by name. Each screen appears only on its area page in `docs/mockups/screens/`, whose top menu links to the front page and the other areas.
- Jinja templates, shared styles and sample data.
- All styling comes from common CSS files: pages carry no style blocks, style attributes, or literal colours or sizes.
- Old mockup files are updated or rewritten, whichever is less work, and no old copies are kept.
- Build plan: `docs/superpowers/plans/2026-11-28-mockup-refresh-build.md`. It builds what is locked; unreviewed screens follow once decided (replaces "decide all first").
- Screen order: Home, playlist, table, chrome, dialogs, onboarding, preferences, about, column interactions.

## Stale in the old plan

- The `stale/` folder step.
- First-run Home and Aurora body face marked as undecided: both shipped.
- Homebrew onboarding states: tools ship inside the app (mg-199).
- Status column visible by default; separate Remark-era default columns.
- Banner and toast states; chrome rules built on a separate brand row and old chips.
- One icon sprite with the code's current icons: icons are per theme (design-system §3.4, mg-215).
- Developer page shows GitHub only.
- Old paths under `apps/media-grabber/`; phase references.

## App-wide

- Buttons: one size and style scale (mg-211). Confirmed on the mockups (design-system §3.5): heights 44 (a screen's main action), 34 (standard) and 28 (rows, toolbars, alerts); styles main, standard, destructive and text-only; icon-only buttons square.
- Button width comes from context, never the label: wide 184pt (pages, forms, picker footers, pickers) and compact 144pt (dialogs, alerts, issue lists, toolbars, Developer links, Grab); text-only buttons hug; pickers sharing a row fill it. Tokens `--btn-w-wide`, `--btn-w-compact`; design-system §3.5 (mg-211, 225). Replaces the single 184pt width and its exceptions.
- Chips stay labelled (223).
- Popups use the compact button width too.
- Tape Deck's filled button follows each palette's accent, Rust lightened to #DE7126; the old amber stays as `--ring-a` for the logo ring (mg-293; 234, 237).
- A damaged copy is one issue with one `Download again`, however many parts are missing (236).
- Issue dialogs: the fix for a Blocked or Problem issue is a main button; Warning fixes, `View` and `Reveal` are standard (228).
- Alerts for a new issue carry `View`, which opens that chip's dialog; the alert stack shows three, with an `N more` row (213, 214). Wording of all 17 issues goes in one table first (212).
- Alerts are 360pt wide, with any action under the text.
- Alerts start with the health level mark; a cleared problem and a saved download use the Healthy check.
- Icons replace text where meaning stays clear; playful in Tape Deck, restrained in Aurora (mg-215, mg-010).
- Popups: all restyled to match the app and each one checked, dropdowns first (mg-227).
- Popups: height capped, long lists scroll (mg-223).
- No bottom banner; health chips and their dialog replace it (see Chrome, mg-216).
- Alerts: bottom-right, slide in from the right, newest on top; timed or closed by hand (mg-217).
- Questions stay centred dialogs.
- Saved-file, playlist and screen-reader alert tickets apply to the new alerts (mg-072, mg-104).
- About tabs are named `The Product` and `The Person`; the top link stays `About` (183).
- `About me`: paragraph 1 tells the range of work as a story, with no team size; paragraph 2 leans on personality. Wording is under discussion (184, 185).
- The Developer headline and `About me` differ by theme, an easter egg: Aurora professional, Tape Deck fun and charming (186). Both paragraphs-one drafts were rejected; the Tape Deck one most (187).
- Both personality drafts need a new approach, though the Tape Deck one was better than its work story (188).
- Personality direction: `At work and at play` for Aurora, `A good break` for Tape Deck; wording still editable (190). Work story direction open (189). Headlines built on `first commit to go-live` were rejected (191).
- Aurora paragraph 1 (193): `My work has spanned marketing platforms, payments and AI video checks, taking me from building features to leading teams. Today I'm a backend engineering lead with 7+ years' experience. I hold an M.Tech from IIIT Bangalore and I'm pursuing an Executive MBA at IIM Kashipur.` No availability sentence. Tape Deck paragraph 1 still open.
- All Tape Deck work paragraphs so far rejected: they repeat the same few facts and phrases; the next ones need different material (194).
- The Tape Deck work paragraph may use different facts from Aurora and tell one story (197). Which story is open (196: hackathon, joining early, or troublesome bugs; not sure yet).
- Tape Deck story: keep discussing, choosing voice and story separately (198).
- Tape Deck work paragraph: no single work story is the main theme; a brief mention is fine.
- Tape Deck work paragraph is a personal introduction, `who is Shardul`, not a themed piece; the story and team-theme drafts are dropped.
- Tape Deck paragraph 1 (204), as sent: `Hi there, Shardul here! I'm a backend engineering lead with 7+ years of professional experience. I've built some softwares and led some teams along the way. I've got an M.Tech from IIIT Bangalore, and I'm back in student mode for an Executive MBA at IIM Kashipur.` A grammar fix is open (205).
- Neither theme's first paragraph mentions availability; this closes 195.
- Bio is final: grammar fix applied to the Tape Deck introduction (205) and both second paragraphs approved, with `a book` in Tape Deck (206). Tab names, headlines and both bios are in the main mockups.
- Headlines (192). Aurora: `Distributed systems by profession. Useful tools by choice.` Tape Deck: `Backend by trade, tinkerer by habit.`
- All centred pages share one column width, 700pt of content by default (design-system §3.6).

## Window sizes

- Every page has a width switcher (Compact 820, Regular 960, Wide 1440; Regular by default), so a screen is not drawn once per layout; only pages whose layout really changes keep drawn variants. The UI is not scaled with the window (218).
- Default window 960pt wide, minimum 820pt. Three layouts: Compact 820-959 (icon-only rail, smaller orb), Regular 960-1439, Wide 1440+ (centred columns, extra width to Title, larger orb). Text, controls, buttons and the logo keep their sizes in all three (design-system §3.7, mg-292; 229, 233).

## Home

- Home rail: Grab above a divider, then All, Downloading, Done, Inactive, then a second divider and Notifications; shown from first launch. Home opens on Grab.
- Grab view: one centred column of orb, headline, field and, on first run only, the steps; no kicker line. The headline is the orb's message.
- After Grab, stay on the Grab view with the field cleared.
- Share, Services and app links open Grab. A detected copied link never switches views; away from Grab it raises an alert with an open button. Its wording, mark and timing are open.
- Tickets: Grab view (mg-277), table views without the field (mg-278), opening Grab for pasted or dragged links (mg-279).
- Table views have no paste field. ⌘V outside a text field, or a dragged link, opens Grab and checks it; no add button.
- Passcode: the dialog opens by itself; after Cancel the reason and Enter passcode remain.
- After a check the orb is hidden (for now).
- The choices card is never more than one row.
- After a check: two cards. Field keeps link and title; second card holds choices and Grab (mg-228).
- Each choice has an icon inside its control; no dots (mg-228).
- Choices card is one row: Type a narrow icon dropdown; Format, Language and Save to equal shares; Grab takes the compact button width (144pt) at every window size (276). At narrow widths those three drop their icons. File name, size and length sit in the top card under the title.
- Type is a dropdown, and so is the audio format: choosing Audio swaps the resolution list for M4A and MP3, with no segmented control (replaces mg-037).
- Picker: the filter sits on the right, larger; Select all and Select none are compact buttons beside it. The queued notice has a close button. The card keeps the height of the unfiltered list, and only the list scrolls once the card reaches the window's limit.
- Playlist link: item count and `Grab all N` (mg-207).
- Planned details are drawn and marked as planned: size, length, file name, picture (mg-085, mg-086, mg-088, mg-092).
- No YouTube check suggestion or setup link (mg-208, mg-257).
- Try again only when retrying could help (mg-229).
- Enter passcode uses an app button (mg-209).
- Settled from tickets: Grab sizing and picker popover (mg-021), Share tip wording (mg-076), drop highlight (mg-023).

## Playlist

- Picker opens only from `Grab all N`, after choices are set (mg-207).
- Picker rows: flat with hairlines, 560pt card (mg-014); size per video and total drawn as planned (mg-089).
- While filtering: `Select all shown`, `Select none shown`, footer adds count shown (mg-230).
- Group: spine, indent, three-state checkbox (mg-019); counts by state, zeros hidden (mg-146).
- `Restart failed` wording (mg-031); Restart on every failed video (mg-067).
- Picker footer: the count line takes the full width, with Cancel and Add right-aligned on the row below.
- The playlist header's three-dot button opens the same icon toolbar as a video row, with hover labels, so the app looks the same everywhere (replaces the named dropdown list).
- The header's checkbox sits in the table's checkbox column, then the arrow, name, counts and menu.

## Table

- Three-dot buttons: video rows show video-level actions, playlist headers group-level actions, both as an icon toolbar; enabled or disabled by status (mg-213, mg-019).
- Quality: downloaded value only, dash until known; no arrow (mg-214).
- Actions menu opens a small toolbar of icon buttons with hover labels (mg-213).
- Status: a distinct icon per status; Status column hidden (mg-233).
- Default columns: Title, Progress, Speed, ETA, Quality, Size, menu; fit without scrolling (mg-083, mg-231).
- Picture beside the title, hideable (mg-087); Video or Audio as an icon by the title.
- Selection actions sit in the Columns button row; all shown, disabled when not offered (mg-234).
- Title filter is a search box (mg-070); failure reason on hover and focus.
- Settled from tickets: filter popovers with clear, live checkmarks, anchored and themed (mg-198, mg-205, mg-203, mg-204); header grip, dividers, resize and reorder (mg-017); status labels, progress bars, plain failure text, live countdown (mg-018, mg-063); Restart on every failed row (mg-067); Destination filter (mg-144); Esc clears selection (mg-069).
- Bugs filed: cut-off headings (mg-231), blank title (mg-232).
- Progress bar: on every unfinished row that has made progress and can continue (downloading, paused, waiting for network, cooling down, queued again), greyed when not moving; none on failed or cancelled rows.
- A failed row's raw tool text is only in its Log action; the hover and focus popup has the plain sentence and no Details control.
- Empty All, Downloading, Done and Inactive views share one layout (orb, heading, message, **Grab a link**, which opens Grab; no paste field), each with its own wording (design-system §4.2.5).
- A column filter popup's own button reads **Clear filter**; the Columns row's reads **Clear filters**.
- Empty views have no Columns button row; All with no downloads uses the Waiting orb.
- Failure popups show today's sentences until next steps are written.
- Narrow windows: Title keeps a minimum width (260pt) and the other columns scroll sideways between the fixed checkbox, Title and actions.
- Sorted and filtered headings use the same bright name; they differ only in which icon is on: the sort arrow, or the filter button filled with the accent colour.

## Column interactions

- Click the column name to sort; sort button removed (mg-280, mg-017).
- Normal order newest first; sort off returns to it (mg-281).
- Row dragging stays visual only, this session; download order unchanged (mg-145).
- Hiding a column clears its filter and chosen sort; default Added at order stays though hidden (mg-282).
- Active filters: shown count and `Clear filters` in the Columns button row (mg-283).
- Filters cleared on reopen; layout and sort kept (mg-284).
- Checkbox, Title and actions fixed while scrolling sideways (mg-285).
- Columns menu: current order, reorder by drag or keyboard, `Reset columns`; Preferences reset stays (mg-286).
- Quality sorts by resolution (mg-287).
- Title is always first and cannot be moved, as Actions is always last (mg-285, 283).
- Resizing a column shows no width readout (284).
- Column interactions accepted 7 Dec 2026.
- Only the sorted column shows an arrow and a brighter name; other sortable names show a faint arrow on hover (mg-280, question 123).

## Empty states and the oracle orb

- Rules, moods and where each shows: design-system §4.2.5 (mg-020, mg-236, mg-237).
- Concept: an oracle's orb that holds everything, "whatever you need". Professional in Aurora, funky in Tape Deck; no cassette or other Tape Deck object.
- On empty tables, first launch and onboarding. All five moods kept.
- The orb follows the chosen palette; the logo keeps its fixed colours.
- Many different media symbols float inside; true 3D movement with the pointer over the whole surrounding area.
- Prototype (the visual reference): `docs/mockups/explore/orb.html`.

## Logo

- Aurora's orb has a soft outer glow in the logo's own colours, on the title bar and on active rows.
- Until then the mockups draw logo 4. Open for discussion: today's logo is styled for Aurora. It should match both themes, with 2D and 3D forms and the shapes and sizes each use needs (mg-238). Replaces the earlier rule of one identical logo in every theme once decided.

## Chrome

- Four always-visible chips: Connection, Sign-in, Tools, Storage; the YouTube check issues sit under Tools (mg-244).
- Levels: Blocked, Problem, Warning, Healthy, each its own shape and colour (mg-210). Issue list: design-system §4.1.
- Alerts only for Blocked and Problem, and again when fixed (mg-216).
- New detection: app update available (mg-245); full disk or unusable folder early (mg-246).
- Title bar: logo and navigation in the macOS title bar, window buttons kept, chips on the row below (mg-029).
- Logo: the prototype's logo 4, 24pt, with a finish per theme; provisional until mg-238.
- Aurora title bar background: tinted with `--panel` over the body colour.
- Logo: progress ring in the chosen theme and palette gradient, never an issue colour; no ring when idle; click goes Home, triple-click opens the orb view (mg-247, mg-239). Drawn in the window of every screen.
- A chip opens a centred dialog: all its issues and warnings, right-aligned actions, by severity then newest first (mg-243).
- A cleared problem raises a new alert; earlier alerts are not edited (mg-216).
- Every alert sits 16pt from the right edge, whatever its length (mg-242).
- Cooldown and site wording is plain and true (mg-240, mg-241).
- A healthy chip's dialog says "No problems found." (mg-243).
- Popups restyled include the passcode panel (mg-227).
- Missing check files: Problem level, with alert and `Download again`; replaces Warning (mg-257, 127).
- Logo ring: equal share per download; unknown progress counts as zero until it finishes (mg-247, 129).
- The ring counts only unfinished downloads, though it can then move backwards (mg-247, 140).
- Tape Deck ring thickness is settled with the logo redesign (mg-238, 130).
- Chrome is split into topic pages: Window, Issue dialogs, Alerts, Buttons and popups, App update (216-219).
- Every page accepts a dragged link: the accent highlight shows while it is over the window, and the drop flashes the border once, then opens Grab where the orb catches it (216, mg-023, mg-279).
- Chrome review 2026-12-03: the Window page is accepted as drawn; in an issue row the level mark sits on the first line of the title; an alert's action button is right-aligned; the two dropdown views are one `Dropdowns` view, the short and long lists side by side with the rest of the page left blank for later popups.
- Dialog width follows the window layout, 420 / 460 / 520pt at Compact / Regular / Wide; text and buttons keep their size (251). Every dialog, the update window included, uses the issue dialog's frame: header, divider, body, divider, button row (254); close button only on the chip dialog (my call). The gallery pages on Dialogs are not in a window and draw the Regular width.
- The background notification is drawn: app name as title, the alert text as body, click opens the chip's dialog, only Blocked and Problem notify (253, mg-072). The interaction-states segment sample keeps its labels for now (255).
- Superseded on 5 Dec 2026 by the alert model below: Notifications is a page in the left rail (below a second divider, with a count badge in the worst held level, or neutral), not a floating pane, button, chip or title-bar entry (267). An alert shows once at the bottom right, three at most, then stays on the page until `Clear all`; a new alert never opens anything on its own. The page is a plain page pane (274, option A of three drawn): a head with the title, a count line and `Clear all`, then full-width hairline rows, newest first, with when under the text and the action at the right on the same line; it shares the pane padding and head with Preferences; empty, it shows the orb with `No notifications`. This replaces the pane, bell, Hide, hidden-pane and reopening decisions (256, 259, 260, 261, 263-266) and the title-bar entry; 261's level colour lives on in the rail badge. Drawn on Chrome → Alerts (mg-217).
- Interaction states is a grid with a name column first and one row per control: main, standard, destructive and text-only buttons, icon button, both chip kinds, field, checkbox, segment, menu row, list row, link. The menu row now shows its states.
- Dialog header icons and issue-row marks sit a pixel higher to centre on the title text; the update window's status icon is 19pt like the other header icons.
- Text-only buttons take the accent colour at rest and underline on hover (262, design-system §3.5). The trial pages for 262-267 and the pane and bell code they used are removed.
- Alerts page draws every kind: saved, new issue, cleared, failed fix, unreadable list with and without a copy, playlist summary, long title and the open list (211).
- The native notification and the app update window are stub pages marked design pending (214, mg-253).
- Dialogs are built from the design-system wording table: 16 question and removal dialogs (counting the variants) and 7 notices, each as the shared card, with error and warning icons added to both theme sprites. The passcode and chip dialogs stay where they were drawn. Drawn in `docs/mockups/screens/dialog*.html`.
- Onboarding is built: five screens (testing, passed, test failed, damaged copy first time, damaged copy returning) in a window with only the window buttons and the name. The failed-test reason is my draft: "MediaGrabber couldn't reach the test video. Check your connection and try again." The earlier version shown is an example. At 820 wide the orb is 300pt (my call).
- Column interactions are built: the Columns menu (all 16 columns in order, Title not hideable, `Reset columns`), reordering in the menu, resizing a column, moving a heading, and moving a row (visual only). Drawn in `docs/mockups/screens/column-interactions.html`.
- Preferences is built from design-system §4.6 and §4.7: nine panes (Downloads, Appearance, Network, Sign-in & cookies, Updates, Privacy, Licenses, Advanced, Diagnostics) on the grouped rail and the one row layout, with variants for the concurrency note, the custom filename (valid and not), a bad proxy, the three sign-in states, an out-of-date downloader and the open technical details. Drawn in `docs/mockups/screens/preferences*.html`. Example values (versions, ports, the privacy excerpt) are samples. The audio format stays a segment here, as the design system says; on Home it is a dropdown.
- The setup panel is removed (mg-257); the passcode panel is drawn once, under Home's Problems.
- A file already in the folder is a warning line of its own with a warning mark on the link card, not an alert; Grab then asks `Download again?` (220, mg-296).
- Picker tools: the filter on the left, Select all and Select none on the right at the standard 34pt height, with the compact width (224, mg-294).
- Justified text is dropped; text stays left-aligned.
- The As drawn width option is removed, and so are the six screens drawn at one width: the width switcher shows every screen at every width (225).
- The App and Developer images (orb, photo) stay as they are. The Product page takes the Mirror layout (the option 1 of the options page, since removed): the orb, name, promise and version, a short paragraph, and one row of four tinted link buttons, built in the main mockups. It replaces the earlier three-block About (mg-220), including its "locked" status; the content is still open.
- The Product page: two short paragraphs under the heading `About MediaGrabber`, with no credit line for yt-dlp and FFmpeg (239, 241, 242). This supersedes the earlier rule that About shows only the app version.
- The Product page text is the same in both themes (245).
- The app update window is the shared dialog card over the dimmed main window, not a window of its own. States: checking, up to date, found, found while downloads run, downloading, installing, failed. The found state has three buttons, `Skip`, `Later` and `Update`, and a `What's new` link. Each state's icon is the table's status icon for that moment, drawn per theme: probing, completed, restart, running, cooldown, failed (mg-253).
- The Product page version line carries a `Check for updates` text link beside the version, turning into a short status while it works (246). The result appears in the app update window, and the page shows only a short status (247). No privacy or update-check mention in the paragraphs (248). The text is final and built in the mockup (244).
- The Product page has three paragraphs. The second is the privacy paragraph, locked in content: your data stays on your Mac; no account, no analytics, no telemetry; logs stay on the computer; the list and history are in the app's own folders. Its exact wording can still be tuned.
- The first paragraph is the scenes-and-stance text (a talk for the flight, a song for the run, a playlist for the weekend; keeping them shouldn't need a browser extension or a website full of ads; a Mac app that turns a link into a file; free and open source under the MIT license). The third is a right-aligned line, `Developed with care by Shardul Lingwal`, in which the name links to The Person tab. Built as drawn.
- Hover, pressed and focus: per-theme character is the direction (229-232). Aurora glows on hover and dims inward when pressed; Tape Deck lifts on hover and loses its shadow when pressed. Pressed moves nothing in either theme.
  - Hover applies to controls only: buttons, chips, fields, segments and menu rows. Table rows get a plain tint.
  - Focus rings stay per theme (Aurora secondary accent with glow, Tape Deck ink), checked for contrast on all six palettes.
  - Links and checkboxes get a quieter hover: underline and colour for links, no hover effect for checkboxes; both keep the focus ring.
  - Built in `screens.css` and drawn on Chrome → Interaction states; written up in design-system §3.8. List rows (the rail) tint like table rows (my call).

## Dialogs

- One card for confirmation, notice, passcode and health chip dialogs (mg-227).
- Every dialog: type icon beside the title. Error = destructive, warning = something failed, info = the rest (mg-015).
- Health chip dialogs use the shared card with their most severe level mark as the icon; each action sits under its issue's text.
- Message is one line; wording shortened to fit (mg-015, mg-250).
- Title asks; message gives only the consequence (mg-250).
- Quit: one true line, no per-state sentences (mg-250).
- Cancel dialogs: `Keep downloading` / `Cancel downloads` (mg-250).
- Return presses the filled button, destructive included; Esc cancels. Replaces first focus on Cancel.
- Uninstall: count of unfinished downloads, no title list (mg-112). Title `Uninstall MediaGrabber?`, button `Uninstall`, so it is not confused with removing a download (276).
- Remove: shows the count; says saved files stay (mg-251).
- Don't ask again: checkbox; single-row remove and cancel dialogs only; bulk remove always asks; Reset settings restores (mg-015, mg-252).
- Unreadable list: untimed alert; Storage problem if no copy was made (mg-255).
- No saving-failed dialog: Storage problem, alert, `Try again`; wording names the right place (mg-256). Replaces the old plan's notice.
- No missing-downloader dialog: onboarding and Tools chip; job-status document updated.
- App updates: own themed window (mg-253). macOS file pickers stay standard. Replaces "every popup" for system pickers only.
- Wording table: design-system §4.9.
- Matching link already listed: active, waiting or paused gets `Already in your list`; failed or cancelled gets `Try this one again?` with `Restart` on that row (mg-289, 134).
- Clear sorting: `Moving rows turns off sorting.`, asked only after a chosen sort (135).
- Remaining dialog wording approved, quit included (136).

## Preferences

- One row layout: consistent labels, fixed control column, shared control sizes (mg-212).
- Toggle off state readable in Aurora (mg-218).
- Privacy is a formatted page (mg-219).
- Steppers show the value once (mg-224).
- Superseded 5 Dec 2026 (see Preferences review): Downloader updates automatically, with a switch, after signed checking (mg-260, mg-157); privacy text corrected meanwhile (mg-261). The downloader no longer updates; mg-260 and mg-157 are dropped and mg-305 removes the updater.
- The Updates pane shows the app's version with its check and update; About shows only the app version (mg-262). The downloader and tool versions show in Diagnostics.
- YouTube sidebar group removed; `Network & sign-in` group holds Network and Sign-in; General keeps Downloads and Appearance (mg-263).
- Superseded 5 Dec 2026: Automatic-update switch replaces the outdated-warning switch once it ships; outdated always warns. Warning switch stays until then (mg-260, mg-061).
- Logs merged into Diagnostics (mg-264).
- Speed limit: switch and typed number (mg-265).
- Proxy: format check, inline error, keep last valid (mg-266).
- Custom filename: insert buttons, example, reject invalid (mg-267).
- Diagnostics: technical rows under closed `Technical details`, included in copied report (mg-057).
- Player settings: Downloads, `After downloading` group (mg-090).
- Diagnostics bugs: stray lines and last-run time (mg-268), silent Copy report (mg-269); retries helper untrue (mg-270).
- Retries helper: `Most times to retry a failed download. Some failures aren't retried.` (mg-270, 133).
- Valid custom filename: only accurately previewable fields, title or ID, ends `.%(ext)s`, no leading `/` or `..`; subfolders allowed (mg-267, question 131).
- `Saves as` preview bug (site as channel, today as upload date, wrong year possible) filed as mg-288; mg-086 and mg-267 depend on it (132).
- Layout LOCKED (4 Dec 2026, 279-285): value rows, strictly fixed width. Group = title, one-line note, card of rows; titles only on panes with two or more groups (proposed with 280, not stated by the user). Row = icon tile, label only, one 240pt control column that every control fills. On/Off is an `On | Off` segment (no switch). Facts are plain text, never boxed. An action is a button on its row; its result is a status line under the row; a button that acts on a version names it. Page action (Run check) in the pane header. Drawn in the real Preferences pages; the pane scrolls inside a fixed window and its rows span the pane width. Wording is still to be reviewed. Options pages in `docs/mockups/explore/prefs-*-options.html` are comparisons only.
- Preferences review (5 Dec 2026, 286-289): the downloader is bundled at a pinned version and never updates on its own, so the Updates pane has only the app's version, a check and one automatic-check On/Off; the downloader and media tool versions appear in Diagnostics as facts. A field can end in a read-only suffix inside the same box (`KB/s`, `.%(ext)s`). A row never carries a result or warning line: a bad value marks its field and an alert says why, and the result of a button (Test sign-in) arrives as an alert. Dropped as unimportant: the custom format example and the "Full Disk Access is off" line. Group titles have a gap above their box; a group's note comes before its box.
- Privacy moved out of Preferences (5 Dec 2026, 294-295): a `Privacy` button joins the About links and opens the statement as a plain-text dialog, written as a list of everything the app does by topic (option A). It names no third-party tool or service and says that a chosen browser's sign-in is passed to the site being downloaded from. The wording follows PRIVACY.md and is to be checked against it line by line before it ships.
- Calls inside the locked layout, not stated by the user: Speed limit is two rows (`Limit download speed` On/Off, `Speed limit` field with the unit inside); the custom filename has an `Insert a field` row of three buttons above the `Custom format` field; Updates has a separate `Check for updates` row; a licence button names its licence; Advanced and Diagnostics are grouped by topic.

## About and Developer

- About: short in-app product page, visually appealing (mg-220).
- `Included tools` and `Diagnostics` rows replaced by a Licenses link; `Report a problem` opens Diagnostics, which gets a report-form button (mg-271).
- `What's new` links to online release notes (mg-220).
- Menu `About MediaGrabber` opens the About page (mg-272).
- About is locked, wording included (139).
- Developer's goal: show skill and work, `This person builds good things` (mg-093, 141).
- Developer drops the `Source code` and `License` rows (143).
- Developer: centred column with identity, two-paragraph bio and one row of icon-and-name links; no headings on the links, no work-with-me block (mg-093; 142, 144, 159, 160, 163).
- Developer bio: paragraph 1 work, education, availability; paragraph 2 projects and interests; 3-5 sentences each, up to about 40 words (162). Content is bundled (148).
- Developer photo and links come from the portfolio and its résumé; the phone number there is not used. Headline is the portfolio's.
- Developer signature: the oracle orb's rings around the photo, as drawn; they may cross the lower part of it (150, 161, 165).
- Releasing the Developer page does not wait for the portfolio fixes (164).
- Developer page: drawn in `docs/mockups/screens/about.html`; photo beside the mockup sources.
- Developer bio approved for now (166).
- About and Developer mockups accepted (208). Their icons, the four link icons included, are placeholders, replaced when icons are discussed.
- About and Developer are built in the main mockups, `docs/mockups/screens/about.html`, by this session; the other build session is stopped (173).
- Main mockups follow the existing structure, not the prototypes' styling: shared parts and controls, the type scale and the button rule. The Developer links are buttons that fit their labels, an exception to the 184pt width; 34pt high (179); tinted boxes with coloured icons (178). The photo is `docs/mockups/developer-photo.webp`.
- The About and Developer prototypes stay; nothing is removed (177).
- `about.html` keeps only the locked About blocks; its Developer link opens the Developer prototype (167).
- Source and license: `Read` on MediaGrabber's Licenses row (mg-290) and a source link on the product page (mg-222); About unchanged (149).
- `Report a problem` on About.
- Support and donation links later, once the accounts exist (mg-274).
- About has only blocks 1 (banner), 8 (open source, Licenses) and 10 (project page, report) (mg-220). Mockup: `docs/mockups/screens/about.html`.
- Usage information moves out of About to a separate page, and to other places where it matters (mg-275).
- Help: fourth top-bar item, also opened by the Mac Help menu; named `Help` (mg-275).
- Also: privacy summary above the full statement (mg-219); first-launch hint on adding links (mg-276).
- Help, later on 8 Dec 2026: the orb never moves or resizes; the answer comes out of it, in equal-width pieces (290). Every answer has the same five parts: headline, three steps, note, button (291). Answers are fixed text and never react to the app's state; a new need gets a new question (292). The two sign-in questions merge into Fix a problem, and Ask gains which quality (293). Fix a problem gains private or unavailable (296).
- Help layout, 8 Dec 2026: the answer lands beside the orb as separate equal-width bubbles, questions underneath (294, 295). With nothing picked the orb sits in the middle; picking a question moves it left, choosing the same one again returns it (296). This replaces "the orb never moves"; its size still never changes. Four questions sit two by two (297). Help uses the app's own buttons, type and tokens (298).
- Help is built into the main mockups (`docs/mockups/screens/help.html`), 8 Dec 2026 (299). Sidebar: Ask, Add links, Fix a problem; top-bar order Home, Preferences, Help, About. The wording is approved page by page: Ask, Add links and Fix a problem on 8 Dec 2026 (303 to 305). Help is accepted and mg-275 joins 0.1.0.
- Icons, 8 Dec 2026 (308): nothing is locked. The libraries, every glyph and the table in design-system §3.4 are all open.
- Media type, Video quality and Audio format in Preferences each start on `Last used`; choosing a fixed value there always wins (8 Dec 2026, 301, mg-327). Audio language follows the same rule; the Downloads folder always starts every new link, with the last-used folder still offered in `Save to` (302, mg-327).
- No other apps for now; list filed for later, hidden while empty (mg-273).

## Onboarding

- YouTube check setup removed everywhere: step, panel, `Set up` actions; setup installs nothing (mg-257). mg-100 and mg-254 dropped.
- Missing check files = damaged copy; `Restart` stays for a stopped check.
- Damaged copy: first-time users have no way into Home; returning users can open it, downloading blocked, Tools chip says why (mg-129, 128).
- Onboarding wording approved, with `Open Home` for returning users (design-system §4.5, 137).
- First-launch hint: `You can also drag a link in.`; sharing is left to the Share tip (mg-276, 138). Home mockups rebuilt with it.
- Shown on every fresh install while the test runs (mg-258).
- Centred orb, headline, one status line, buttons; no checklist (mg-258).
- `Continue` disabled while testing; after failure `Try again` and `Continue anyway` (mg-258).
- Damaged copy: `Download again` (download page) and `Check again`; points to the page; shows the version installed before the current one, if any (mg-129).
- Returning users get their own repair wording (mg-258, mg-129).
- Test run shows no progress today (mg-259).
- Orb approved in both themes with rings and lights; mood order: drag, Searching, Clouded, Waiting or Resting.
- App tour after fresh install or update: low priority, not designed yet (mg-235).
- Onboarding never mentions the test video; the privacy page covers it (7 Dec 2026).
- A failed check has two lines: offline (asked of the network monitor, not guessed from the failure) and everything else (mg-258, 281).
- The status area is two lines in every state, so buttons never move (mg-258).
- Failure messages put each sentence on its own line. Onboarding accepted 7 Dec 2026.
- A returning user's `Check again` stays on the repair screen: `Checking…`, buttons disabled, Home opens when the copy is fine (mg-129, 280).

## Orb with downloads

- Exploring both: a checking animation and a Grab animation. With the large orb on the Grab view, revisit what each should be. No ticket until the design is agreed.

## Hidden orb view

- Triple-click on the top-left logo (or a similar gesture) opens a trippy rotating-orb view, in-app or full screen; low priority, not designed yet (mg-239).

## Outside the app

- Rewrite the README (mg-221) and redesign the product page on GitHub Pages (mg-222).

## Screenshot tool

- Run folder: start time, then theme, `flow-` and `scene-` parts for options passed (mg-225).
- No theme subfolders; every image name ends with its theme, e.g. `home-video-aurora.png` (mg-225).
- `.DS_Store` is ignored (mg-226).

## How we review

- Plans, tickets and the design system are open to discussion: recommend what is best for the app in the long run.
- All of one screen's questions in one message. Question ids continue; never reused.
- Each question: id, question, description, options, recommendation.
- Clickable references first (files alphabetical, browser links for mockup pages); each question names its screenshot or mockup.
- Each decision is checked against tickets.

## Unconfirmed calls (proposed, not explicitly approved)

- Priority and points on mg-260 to mg-270 are suggestions.
- Priority and points on mg-271 to mg-273 are suggestions; filing mg-273 for later was not asked for.
- Priority and points on mg-274 are suggestions.
- mg-275: component `about`, priority and points are suggestions.
- Priority and points on mg-276 are suggestions.
- Priority and points on mg-280 to mg-289 are suggestions.
- Logo ring: hidden when idle; the orb still spins while downloading; paused downloads count as unfinished.
- mg-029 points: 2 today, suggested 5.
- Priority and points on rows filed 2026-11-28 are suggestions (includes mg-250 to mg-259).
- `Try this one again?` message `It's in your list but didn't finish.` is a draft.
- Preferences group titles appear only on panes with two or more groups (proposed with 280, not stated by the user).

## Still open

- All screens reviewed. Closing the unconfirmed calls: design and wording done; Developer page, then ticket priority and points. The link colour and tab name comparison pages are removed (207). The Tape Deck second paragraph ends `If something here sounds like you, come say hello.` (209), in the mockups. No question open. Next question id: 249.
- Priority and points on mg-290 are suggestions.
- Dialog review used ids 50-64; the mockup build also used some of these for other questions (title bar background is its 54).
- Logo design itself (mg-238).
- The Product page: the paragraph's content is under discussion.
- Minimum window height: not set.
- Checks run on 3 Dec 2026 in Chrome for Testing: every page in six palettes and three widths for overflow, and every palette's text, border and control colours for contrast. Width: the only real fault was two alert texts too long for one line, now shortened (`Couldn't update the downloader: offline.`, `Couldn't read your download list.`). Rows below the window edge on the Table pages are cut off rather than scrolling. Contrast was then fixed: Tape Deck's dim and faint text are darker (#6E604B, #6A6068, #5B6269), Aurora's faint text is lighter, and every text colour now reaches 4.5:1 on every surface of its palette, raised panels included. New tokens `--accent-ink` and `--danger-ink` (Aurora: the accent and danger themselves; Tape Deck: darker) carry text, icons and thin lines; Tape Deck's warning amber is darker; the destructive button has its own fill and label tokens (`--danger-fill`, `--on-danger`) so its label reads in Tape Deck. Progress bars, status icons, selection outlines and drag lines use the ink colours. The focus rings passed already. One note: the Tape Deck Teal accent behind a dark icon is 4.1:1, fine for an icon, and no text sits on it.

- Remove `.DS_Store` files git already tracks (user's git command).
- Parent design spec still describes Homebrew steps (mg-199).
- Everything common comes from named role tokens (3 Dec 2026): `screens.css` holds no literal length (the checker fails on one); sizes live in `tokens.css`. Standard page: gutter 30pt, top and bottom 22pt, one 760pt column including the gutters, cards and dialog bands 22pt side padding, tables full width, Preferences left-aligned beside its rail on the same gutter and column. Written in design-system §3.6. The Notifications page now uses the shared column; Preferences rows narrow from 760pt to 700pt; Grab, Developer and Help take the shared top and bottom padding.
- Mockup page frame (3 Dec 2026): every page's content column is one fixed width, `--doc-w` (the Wide window plus the side padding), so title, captions and windows start at the same left edge on every page. It used to size to the widest content and centre, so each page started elsewhere. On a narrower browser the column scrolls sideways.
- Rail counts cap at 99 and read `99+` from 100 (Notifications, Inactive, any later count); drawn on Chrome → Alerts. In the icon-only rail the badge is anchored at the icon's centre so a wide badge does not cover the icon.
- Chrome approved by the user on 4 Dec 2026: all six topic pages (Window, Issue dialogs, Alerts, Buttons and popups, App update, Interaction states). The rail-count cap is mg-302.
- Mockup audit against this log (4 Dec 2026), measured on all 34 pages in three layouts: button sizes follow the rule (heights 44, 34, 28; widths 184 and 144). Fixed: Notifications row buttons and the Grab view's `Try again` and `Enter passcode` now use the compact width; the About and Developer links fit their labels and sit centred, as decided (179), instead of sharing the row equally; the three custom-filename insert buttons fill their row, so they no longer run past the window. Dialog widths are 420 / 460 / 520 and every alert is 360 wide, 16 from the right edge.
- Tickets brought level with the mockups (4 Dec 2026, each claim read against the app code): mg-211, mg-217, mg-227 and mg-253 updated; mg-302 (rail count cap), mg-303 (one page layout from shared sizes) and mg-304 (per-theme hover, pressed and focus) filed.
- Every rail collapses to icons in Compact, not only Home's: Preferences, Help and About too (277). Each item has an icon with its name on hover; Preferences' group captions become dividers. Four icons added to both sprites (lock, pulse, question, person) as placeholders until the icon set (mg-010).
- Alert model (5 Dec 2026, replaces the Notifications page and "a new alert never opens anything"): an alert has a popup at the bottom right and a floating Notifications pane over the right side of the window, opened by the rail's Notifications row and closed by its own button. Important alerts open the pane by themselves, with the new one on top and unread, and are not also shown as popups: a new Blocked or Problem issue, a failed download, a playlist summary with failures, an unreadable download list, and a failed fix from a chip's dialog. A saved download, a playlist summary with no failures, a cleared problem, the limit-settling notice and the report-copied confirmation only pop up (timed), raise the unread count, and join the pane's list while it is open. The rail badge is the unread count in the worst unread level. The pane has Mark all read, Clear all and close. Drawn on Chrome → Alerts (mg-217, mg-312).
- Download results are alerts (5 Dec 2026): a saved download and a failed download both raise an in-app alert (the failed one is untimed, with Restart, and opens the pane), and while the app is in the background also a native macOS notification; a playlist sends one summary. Blocked and Problem issues notify natively too; a cleared problem and a failed fix do not (mg-310, mg-311). This replaces "per-job failures raise no alert" and "only Blocked and Problem notify".
- Simultaneous downloads stays in Preferences (5 Dec 2026); the "still running" line under the stepper is an alert, drawn on Chrome → Alerts (mg-309).
- Release 0.1.0 holds every designed and approved item (5 Dec 2026); the Onboarding, Help and Column-interactions rows join it when those pages are accepted.
- Notifications pane revised (5 Dec 2026, replaces the rail row and read state in the alert model above): the pane is opened and closed by a bell icon button in the title bar, after the four page links and a thin separator, with a count badge; the left rail has no Notifications row and no second divider. There is no read or unread state: alerts stay until Clear all or until the app quits, are not saved, and the badge counts what the pane holds. The pane's Clear all is hidden when it is empty. Drawn on Chrome → Alerts (mg-312). The four page links are still text in the mockups; the move to icons is not drawn yet.
- Background notifications switch (5 Dec 2026): Preferences → Downloads has a `Notify in the background` On/Off row, On by default, after Clipboard detection; Off silences every native notification. The result of Test sign-in and a refused proxy address are timed alerts (Healthy check or Warning mark) that only pop up; both are drawn in the Notifications pane's every-kind list. What the app shows when macOS itself blocks notifications is not designed yet (mg-315).
- Updates row locked 6 Dec 2026: the version is read-only text inside the control with the button beside it (drawn in `screens/preferences-updates.html`); an update found shows `1.0.0 → 1.1.0` and the button becomes Update.
- Uninstall entry point (6 Dec 2026): Preferences → Advanced has a `Remove` group below Reset with a destructive `Uninstall…` button that opens the existing confirmation dialog; the code already has the button, the design did not.
- Diagnostics (6 Dec 2026): four groups (Health, a closed Technical details section, Report, Logs). Health labels are plain words and developer terms stay in Technical details. Only MediaGrabber's version is shown; the downloader and media tools show a state, which supersedes the earlier line that their versions appear in Diagnostics as facts. Last check is saved across launches and counts the onboarding check (mg-317); before any check it reads Not checked yet and every other row is live. Run check never starts by itself. Cookie source leaves Technical details, the Health line is dropped, "Helper port" is kept, and the Share button reads Share diagnostic bundle.
- Icons, 12 Dec 2026 (309): row status and level icons are drawn next, together. Drawn as proposals, awaiting review: eleven per theme, with Healthy sharing Saved and the error dialog sharing Failed.
- Icons, 13 Dec 2026 (316): row status is drawn from scratch as the orb family; each state has its own outline and stays distinct at 16px. Approved (317) and drawn in the table and Icons mockups. The 12 Dec status and level proposals are rejected.
- Icons, 13 Dec 2026 (318-320): no themed finishes and no fixed status colours. Row status is drawn and coloured like the Home set; only Failed is red. Probing is a magnifier holding the orb. Supersedes the flat version approved as 317.
- Icons, 13 Dec 2026 (321, 322): level marks are the orb family, coloured by severity, drawn like the Home set. Dialog header icons are still placeholders.
- Icons, 13 Dec 2026 (323, 324): title bar icons are the familiar objects (house, sliders, ?, i, bell; wifi, key, wrench). The Storage drive is rejected and still open.
- Icons, 13 Dec 2026 (325): the Storage chip is an opened hard disk (platter and arm).
- Icons, 13 Dec 2026 (327): dialog headers are road signs: square i (question), triangle ! (warning), octagon ! (destructive confirm). The rejected drafts with × stay out, as × only means close.
- Icons, 13 Dec 2026 (328-331): table controls are solid wedges; sort is a stemmed arrow so it differs from the disclosure wedge. The line-stroke and deck-part directions are rejected.
- Icons, 13 Dec 2026 (332, 333): choice and field glyphs are familiar objects (camera, two-note, monitor, globe, folder, picture, share box, magnifier, tick, ×). The deck-gear and orb-family directions are rejected.
- Icons, 13 Dec 2026 (334, 335): the last six are network and gauges (branch, two people, work tiles, @, gauge, ID badge). Official GitHub and LinkedIn marks are not used.
- Icons, 13 Dec 2026 (336-338): the empty placeholder sprite files are removed. Preferences rows show their own subject, reusing locked drawings; seven are new (two-way arrows, clipboard, pointer, theme disc, palette, relay, copy).
- Failure wording, 28 Dec 2026 (339): one problem has one sentence under the paste field, on the row and in the notification; it names no site and ends "try again". The mockups show the listed sentences.
- Icons, 28 Dec 2026 (340): no system symbol or text glyph stands in for an icon. Added: a chain link with a pointer for the drag-a-link hint, two facing wedges for an unsorted column, and solid minus and plus for steppers. The hand drawings are rejected, as a hand does not read at 13px.
- Learn more button, 28 Dec 2026 (341): the text arrow becomes the drawn open icon, after the words.
- Health and dialogs, 28 Dec 2026 (342): a list that cannot be saved offers Show file, not Try again; chips stay neutral until the first check; hidden untimed alerts return; the save-failed quit and share-failed dialogs have set wording.
- Long alerts and uninstall count, 29 Dec 2026 (343): an alert that stays wraps its text in full, a timed one stays one line; the uninstall line counts "1 unfinished download stops" or "N unfinished downloads stop".
- Health sentences, 29 Dec 2026 (344): the unsaved-list sentence is "Move the old file, then reopen MediaGrabber."; a damaged copy names every missing part, with a combined second sentence when the file checker and the YouTube check are both missing.
- Failure next steps, 29 Dec 2026 (345): a download page that cannot be opened offers Copy link on an alert that stays; a failed diagnostics share says to use Copy report instead.
- Preferences and Diagnostics, 29 Dec 2026 (346): Connection reads Online or Offline, with no VPN detection; sharing the bundle asks in a dialog listing each file and size; Read opens a licence in a long-text dialog with Project page and Close; the Updates pane learns of a new version itself and Update opens the update library's window until mg-253.
- Name clashes, 29 Dec 2026 (347): a taken file name asks Skip, Replace or Save with a new name while the download runs; the picker marks videos whose file is already in the folder and offers one choice for all of them.
- Unfinished files, 29 Dec 2026 (348): Downloads gains Keep unfinished files, a picker of 7, 15, 30, 90 days or Never, 30 by default.
- Waiting downloads, 29 Dec 2026 (349): the clash dialog says what Replace does to the old file; Cancel, Remove and Cancel all ask before deleting a download still waiting for its name; the picker marks nothing when the name format needs the channel or date.
- Clash and batch wording, 29 Dec 2026 (350): the clash dialog names the file Replace removes; a Cancel or Remove covering several downloads shows one dialog, which adds that downloads not yet saved are deleted; a saved row with no length reads Length not checked.
- Table order, 29 Dec 2026 (351): live numbers refresh twice a second; Progress and ETA sorts re-order every 3 seconds; Speed and Remark do not sort.
- Complete downloads, 29 Dec 2026 (352, replaces the batch wording of 350): Cancel does not apply to a download waiting for its name; only Skip, Remove and Uninstall discard it, and Remove and Uninstall always warn. The clash buttons are Skip (text only), Replace and Keep both, and a long file name is shortened in the middle.
- Keep both, 29 Dec 2026 (353): the playlist picker's choice is named Keep both, like the dialog button.
- Row feedback and dialog captions, 30 Dec 2026 (354): the row whose actions are open is highlighted; a status icon's hover names the status, or the reason on a failure; each mockup dialog says when it appears.
- Table hover and length note, 30 Dec 2026 (355): a status icon's hover adds the short detail to the status name; a saved row says nothing about an unchecked length, which only the job log records.
- Playlist row, 30 Dec 2026 (356): a playlist is an ordinary table row with a caret, progress bar and count, replacing the tall tinted group header.
- Mockup set, 30 Dec 2026 (357): chip dialogs, alerts, row hover texts and update window states are each drawn on one screen; the index is three columns for page, tab and screen.
- Move to Applications, 30 Dec 2026 (358): the dialog says "Move it to get the updates that keep downloads working." and the Tools warning says "Move it to get the updates that keep downloads working. Your downloads stay where they are.", naming what the user loses rather than only that the app cannot update.
- Remove, cancel and uninstall wording, 30 Dec 2026 (359): messages say what the user loses and keeps in their own words, with no "saved", "unsaved", folders or app internals.
