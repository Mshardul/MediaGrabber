# MediaGrabber — Design System

**Status:** draft, tracks §5 of the design spec **Date:** 2026-08-28 **Working name:** MediaGrabber (final name — Phase 13 / spec §14)

This is the source of truth for visual design. Mockups in `mockups/` mirror these values; if they disagree, this file wins.

---

- [1. Concepts](#1-concepts)
- [2. Themes](#2-themes)
  - [2.1 Tape Deck](#21-tape-deck)
  - [2.2 Aurora](#22-aurora)
- [3. Shared structure (theme-independent)](#3-shared-structure-theme-independent)
  - [3.1 Spacing scale (4pt)](#31-spacing-scale-4pt)
  - [3.2 Type scale](#32-type-scale)
  - [3.3 Motion](#33-motion)
  - [3.4 Iconography](#34-iconography)
- [4. Components](#4-components)
  - [4.1 App chrome](#41-app-chrome)
  - [4.2 Home](#42-home)
    - [4.2.1 States](#421-states)
    - [4.2.2 Paste field + runway](#422-paste-field--runway--the-hero)
    - [4.2.3 Downloads table](#423-downloads-table)
    - [4.2.4 Playlist group in the table](#424-playlist-group-in-the-table)
  - [4.3 Playlist picker (modal)](#43-playlist-picker-modal)
  - [4.4 Alerts](#44-alerts)
  - [4.5 Onboarding](#45-onboarding)
  - [4.6 Preferences](#46-preferences)
  - [4.7 Diagnostics](#47-diagnostics)
  - [4.8 About](#48-about)
  - [4.9 Dialogs](#49-dialogs)
  - [4.10 SkinnedSegment](#410-skinnedsegment)
  - [4.11 SkinnedPicker](#411-skinnedpicker)
  - [4.12 Help](#412-help)
- [5. Palette token sets](#5-palette-token-sets)
  - [5.1 Token list](#51-token-list)
  - [5.2 Tape Deck palettes (light)](#52-tape-deck-palettes-light)
  - [5.3 Aurora palettes (dark)](#53-aurora-palettes-dark)
- [6. Implementation notes](#6-implementation-notes)

---

## 1. Concepts

| Term | Meaning |
| --- | --- |
| **Theme** | Visual identity: **Tape Deck** or **Aurora**. Sets type, shape language, elevation style and the logo's finish. |
| **Palette** | A colour variant _within_ a theme. Three per theme. Swaps colour tokens only — type, radii, spacing and the logo are unchanged by palette. |

User picks a theme, then a palette. Default: **Aurora / Mint & Iris**.

Light/dark orientation is fixed per theme: **Tape Deck is light**, **Aurora is dark**. Every palette declares a complete token set on `:root[data-theme=…][data-palette=…]`.

---

## 2. Themes

### 2.1 Tape Deck

Warm, tactile, nostalgic hi-fi. Light-first.

| Axis | Value |
| --- | --- |
| Display face | **Bricolage Grotesque** 700 / 800 — headlines, wordmark, Go button |
| Body face | **DM Sans** 400 / 500 / 700 — UI text, table cells, field labels |
| Utility face | **DM Mono** 400 / 500 — chips, status pills, table headers, data, kicker |
| Border | 2px solid `--ink` on structural edges; 1.5px on chips / pills / small controls |
| Radius | window 14 · card 12 · control 8 · pill 20 · chip 6 (px) |
| Elevation | **hard offset shadow** — `8px 8px 0 rgba(0,0,0,.35)` on the window; controls get none |
| Header ground | `--brand` (the palette's deep hue), text in `--surface` |

### 2.2 Aurora

Luminous, calm, premium. Dark-first.

| Axis | Value |
| --- | --- |
| Display face | **Sora** 600 / 700 — headlines, wordmark, Go button, section headings |
| Body face | **IBM Plex Sans** 400 / 500 / 600 — UI text, table cells |
| Utility face | **JetBrains Mono** 400 / 500 — chips, status pills, table headers, data, kicker |
| Border | hairline — `1px solid --stroke` (a low-alpha white) on structural edges; `--hair` for table row rules |
| Radius | window 18 · card 14 · control 9 · pill 20 · chip 7 (px) |
| Elevation | **glow** — `0 0 0 1px --glow-a, 0 0 32px --glow-b` on the paste console; window uses a deep soft shadow `0 24px 60px rgba(0,0,0,.6)` |
| Header ground | title bar tinted with `--panel` over the body colour, plus the divider |

---

## 3. Shared structure (theme-independent)

Layout, spacing, iconography, copy voice, and component anatomy do **not** change between themes — only their surface styling does.

### 3.1 Spacing scale (4pt)

`4 · 8 · 12 · 16 · 22 · 30 · 44` px — tokens `--sp-1 … --sp-8`.

### 3.2 Type scale

"Display" weight is Aurora semibold, Tape Deck heavy. "Strong" is Aurora semibold, Tape Deck bold.

| Role | Face | Size | Weight | Tracking | Line height |
| --- | --- | --- | --- | --- | --- |
| Hero headline | display | 32 | display | −.03em | 1.04 |
| Onboarding headline | display | 26 | display |  | 1.05 |
| Page title | display | 20 | display |  | 1.2 |
| Section heading | display | 18 | display |  | 1.3 |
| Brand | display | 16 | display |  |  |
| Dialog title | display | 15 | display |  |  |
| Large button | display | 14 | display |  |  |
| Button | body | 12 | semibold |  |  |
| Body | body | 13 | regular |  | 1.6 |
| Strong body | body | 13 | strong |  | 1.6 |
| Small / helper | body | 12 | regular |  | 1.5 |
| Strong small | body | 12 | strong |  | 1.5 |
| Field | mono | 13 | regular |  |  |
| Kicker / eyebrow (uppercase) | mono | 11 | regular | .16em |  |
| Table header (uppercase) | mono | 10 | regular | .08em |  |
| Data | mono | 11 | regular |  |  |
| Badge | mono | 10 | semibold |  |  |

### 3.3 Motion

`--ease: cubic-bezier(.2,.7,.2,1)` · `--dur: 160ms` for state transitions. Spin animations are linear. **All animation is disabled under `prefers-reduced-motion: reduce`.**

### 3.4 Iconography

Icons replace text wherever the meaning stays clear: playful in Tape Deck, restrained in Aurora. An icon-only control keeps a spoken label and a name on hover or focus.

Icons are **drawn for the app as SVGs, one drawing per theme** — the only axis where the two themes draw differently: Tape Deck draws flat two-colour prints: solid shapes with no outline, plus paper-coloured cut-outs. Aurora draws thin glass line-art with a faint tint and a soft glow. Both use a 24-unit grid. Colour follows one rule in both: the palette's first colour is the main body (the dominant colour) of every icon, and the second colour appears only as a small accent. Remove takes the danger colours, and a glyph on a filled button takes that button's label colour. Within a theme every glyph shares one drawing style — never mixed. Only the glyphs listed below are bundled, as an asset catalog.

**Home set (drawn, locked).** The drawings below are final: only the user reopens them. Shown for both themes on the Icons mockup page: pause, resume, cancel, restart, restart-with-sign-in, enter-passcode, force-start, reveal, open, log, remove, more, the four rail glyphs (all, downloading, done, inactive) and grab. Grab is the orb inside four viewfinder corners (capture), drawn at 18px on the Grab button, where every other icon is 15px. Cancel is a stop square, so × only ever means close. **Where the drawings live.** Every drawn icon is one SVG file per theme in `Resources/Icons/aurora/` and `Resources/Icons/tapedeck/`: a 24 by 24 viewBox and plain paths whose `class` names its role (primary, secondary, tint, cut-out) and never a colour. The mockups build their sprites from these files, and the app draws the same paths with its own small renderer and fills each role from the current palette, so the two cannot drift and no SVG library is needed. The Phosphor and Lucide names in the table below are the proposals for every glyph not yet drawn.

**Row status set (drawn, locked).** The orb family: each state is the app's orb changed so that its outline tells it apart at 16pt. Queued is an orb with another behind it; probing is a magnifier holding the orb; paused is the orb split in two; waiting for network is two brackets and a dot; cooldown is a crescent with a spark; completed is a disc with a tick; cancelled is a ring holding a stop square; failed is a cracked orb. They are drawn and coloured exactly like the Home set, following the palette; only failed takes the danger colour.

**Level set (drawn, locked).** The orb with something added to it, drawn like the Home set and coloured by severity. Healthy is the orb with a tick, the same drawing as completed; Warning is the orb with a small second orb; Problem is the orb beside an exclamation mark; Blocked is the orb with a bar across it.

**Title bar set (drawn, locked).** Familiar objects, drawn and coloured like the Home set: a house (Home), three sliders (Preferences), a circled ? (Help), a circled i (About), a bell (Notifications), and for the chips wifi arcs (Connection), the sign-in restart's key (Sign-in) a wrench (Tools) and an opened hard disk with its platter and arm (Storage). Tape Deck draws them in the bar's text colour with an amber accent. In both themes unselected title bar icons stay at full strength; the pill behind the icon alone marks the current page.

**Dialog header set (drawn, locked).** Road signs, so each kind keeps its own outline without colour: a square with an i for a question, a triangle with ! for a warning, an octagon with ! for confirming something destructive. The first follows the palette, the others take the warning and danger colours. None uses ×, which only means close.

**Table control set (drawn, locked).** Solid wedges. Sort is a wedge with a stem (an arrow), up or down, and a column that can sort but is not sorted takes two facing wedges; the disclosure triangle is a plain wedge, right when closed and down when open, and dropdown pickers use the open one. Filter is a funnel, the columns menu a framed table with its middle column filled, and the drag grip six dots. In the table header these take the header's text colour; the grip in the columns menu stays faint.

**Choice and field set (drawn, locked).** Familiar objects: a camera (video), a two-note (audio), a monitor (quality), a globe (language), a folder, a framed picture, a box with an up arrow (share), a magnifier (search), a tick and ×, a chain link with a pointer (the drag-a-link hint), and solid minus and plus (steppers). They follow the palette; the tick in a checkbox takes the box's text colour, and the thumbnail placeholder and a row's video or audio mark stay faint.

**Link and page set (drawn, locked).** A branch graph (GitHub), two people (LinkedIn), work tiles (Portfolio), an @ sign (Email), a gauge (Diagnostics) and an ID badge (the Developer page and the sign-in scope row). The GitHub and LinkedIn glyphs are the app's own, not those companies' logos. On the tinted link buttons they take the button's colour.

**Preferences row set (drawn, locked).** Each row shows its own subject and reuses the drawing that subject has elsewhere in the app. Seven are only used here: two-way arrows (simultaneous downloads), a clipboard, a pointer (open on double-click), a half-filled disc (theme), a palette, a relay (proxy) and two sheets (copy).

_Open: "what's new" has no drawing yet; no screen shows it._

**Rendering.** Each glyph is a template image tinted with the current context colour (`--text`, `--dim`, `--accent`, `--danger`, …). An `Icon` SwiftUI view takes a semantic case (`Icon(.pause)`), reads the active theme from `ThemeEnvironment`, and resolves the right asset. Nominal size 16px in dense spots (row actions, table headers, chips), 15px in nav, up to 20–22px in onboarding.

**Glyph set** (semantic name → Phosphor Bold / Lucide):

| Where | Semantic | Phosphor Bold | Lucide |
| --- | --- | --- | --- |
| Rows and playlist actions | more | `dots-three` | `ellipsis` |
| Rows and playlist actions | pause | `pause` | `pause` |
| Rows and playlist actions | resume | `play` | `play` |
| Rows and playlist actions | cancel | `stop` | `stop` |
| Rows and playlist actions | force-start | `arrow-line-up` | `arrow-up-to-line` |
| Rows and playlist actions | retry (also Updates) | `arrow-clockwise` | `rotate-cw` |
| Rows and playlist actions | retry-with-cookies | `key` | `key-round` |
| Rows and playlist actions | enter-passcode (also privacy, Full Disk Access) | `lock` | `lock` |
| Rows and playlist actions | reveal-in-Finder | `folder-open` | `folder-open` |
| Rows and playlist actions | open-in-browser | `globe` | `globe` |
| Rows and playlist actions | remove | `trash` | `trash-2` |
| Rows and playlist actions | show-log (also licences) | `file-text` | `file-text` |
| Links | whats-new | `sparkle` | `sparkles` |

Lucide has no brand logos, so the Aurora GitHub and LinkedIn glyphs are still to be chosen. The running row has no status glyph: it shows the motif spinner. Icons for individual Preferences rows are not chosen yet.

A logo design for both themes, in 2D and 3D forms, is still open; until it is decided, the following applies. The logo is **not** in this set — it is `MotifView`, a drawn SwiftUI shape: one conic-gradient orb (`#5EF2C8, #8B7BFF, #FF7A6B, #5EF2C8`), with the same colours under every theme and palette and a finish per theme. Aurora: a soft glassy highlight, shaded edge and soft outer glow in the logo's own colours, the same on the title bar and on rows. Tape Deck: a thick ink outline, hard shadow and flat highlight. 24px in the title bar (6s spin while a download runs, inside the progress ring of §4.1), 14px on actively-downloading rows (2s spin).

The `warning` glyph is reused for the "limit still settling" alert (§4.4) — no new glyph is introduced for it.

### 3.5 Buttons

- **Heights** — 44pt for a screen's main action, 34pt standard (matching pickers and segments), 28pt for rows, toolbars, dialogs' lists and alerts.
- **Styles** — main (`--go-fill`), standard (`--panel` with a `--stroke` border), destructive (`--danger-fill`, label `--on-danger`) and text-only. In an issue dialog the fix for a Blocked or Problem issue uses main; Warning fixes, **View** and **Reveal** use standard.
- **Width** — a button's width comes from where it sits, never from its label. There are two fixed widths, the tokens `--btn-w-wide` (184pt) and `--btn-w-compact` (144pt), and no other. Use them like this:
  - **Wide** — pages, forms, link cards, picker footers and empty views. Dropdown pickers use it too.
  - **Preferences rows** — every control, buttons included, fills the control column (§4.6).
  - **Compact** — dialogs, popups, alerts, issue lists, toolbars and Grab.
  - **Text-only buttons** hug their label, because they have no visible box to equalise. The label takes the accent colour (Tape Deck: the link colour) so it reads as clickable at rest, and is underlined on hover; a link is underlined at rest.
  - **Link buttons** on About and The Person (§4.8) fit their label, like text-only buttons, and are tinted.
  - **Pickers that share a row with other controls** fill their share of it, like fields (the Home choices row, §4.2.2).
  - **Icon-only buttons** are square at the same heights.
  - A new button takes the width of its context. A new width, `auto` or a one-off value is a change to this section first. Labels are written to fit 144pt, with the longest today at 141pt including padding.

### 3.6 Centred pages

Every page laid out as one centred column (the Grab view, About, Developer, Help and later pages of the same kind) uses the same width: 760pt at most with 30pt padding each side, so 700pt of content in the default window. It narrows with the window. Cards in dialogs and the playlist picker keep their own widths.

Page sizes come from named role tokens in `tokens.css`, never from numbers in a page rule: `--page-gutter` (30pt, side padding of every page), `--page-pad-y` (22pt, top and bottom padding), `--column-w` (760pt including the gutters), `--page-content-w` (700pt, the content width), `--card-pad-x` (22pt, side padding of cards and dialog bands). Preferences is left-aligned beside its rail on the same gutter, with rows no wider than `--page-content-w`. Tables run the full width of the content area. Every other size (icons, strokes, nudges, control widths, radii of glows) is a role token in the same file; the mockup checker fails on any literal length in the mockup stylesheets under `css/`.

### 3.7 Window sizes

The window opens at 960pt wide and is never narrower than 820pt. Three layouts follow its width. Text sizes, control sizes, button heights and widths (§3.5) and the logo are the same in all three; only the layout and the large decorative parts change.

| Layout | Width | What changes |
| --- | --- | --- |
| Compact | 820–959pt | Every rail (Home, Preferences, Help, About) shows icons only, with labels on hover and for VoiceOver, and badges stay; Preferences' group captions become dividers. The orb is smaller. |
| Regular | 960–1439pt | The layout drawn throughout this document. The default window. |
| Wide | 1440pt and up | Page columns widen to 960pt, centred. Extra table width goes to Title. The orb is larger. |

Orb sizes (Compact / Regular / Wide): Grab view 340 / 380 / 480pt, empty views 380 / 420 / 520pt, onboarding 380 / 420 / 520pt, Help 230 / 250 / 340pt, About 190 / 200 / 280pt. Each is the largest size that fits its screen with the page's other content. Help's scene widens to 1100pt at Wide. How the Preferences, Help and About rails collapse in Compact is set when those layouts are drawn.

### 3.8 Interaction states

Each theme answers the pointer, a press and the keyboard in its own character. Drawn in `docs/mockups/screens/chrome-states.html`.

- **Hover** applies to controls: buttons, chips, fields, segments and menu rows. **Aurora** adds a 1pt accent edge and a soft accent glow (a chip with an issue keeps its level colour). **Tape Deck** lifts the control 1pt up and left and gives it a 3pt hard ink shadow. List rows and table rows only take a plain tint (6% of the text colour).
- **Pressed** moves nothing in either theme. **Aurora** dims inward with an inner accent glow. **Tape Deck** loses its shadow and takes a thin inner ink line. List and table rows tint to 12%.
- **Keyboard focus** shows only for the keyboard. **Aurora**: a 2pt `--accent-2` ring offset 2pt with a soft glow. **Tape Deck**: a 2pt ink ring offset 3pt. Rows use an inset ring. Contrast is checked on all six palettes.
- **Links** thicken their underline on hover and keep the focus ring. **Checkboxes** have no hover effect and keep the focus ring.
- **Disabled** is 45% opacity, with no hover, press or focus.
- Reduce Motion removes every transition and animation (§3.3).

---

## 4. Components

**Popups** (dropdowns first, then menus, filter lists, dialogs and panels) match the app in both themes. Popovers have a height limit and long lists scroll.

### 4.1 App chrome

- **Title bar** — the app extends into the macOS title bar and keeps the system's close, minimise and zoom buttons; the system title is hidden. It holds the wordmark (logo + name) on the left and, on the right, the nav (`Home · Preferences · Help · About`) as in-app page links, each an icon button (§3.4) that shows its name on hover and speaks it to VoiceOver; the active page gets a filled background (Aurora: `--panel-hi`, on the tinted bar; Tape Deck: `--panel`). After the four links come a thin separator and the **Notifications** bell, an icon button that opens and closes the Notifications pane (§4.4); it takes the same filled background while the pane is open and carries the count badge of §4.4. Diagnostics is not a nav item — it is a Preferences pane (§4.6); Help (§4.12) and About (§4.8) are also top-level destinations. The health strip sits on the row below. The title bar is the only chrome that stays fixed regardless of page. Dragging and double-clicking its empty areas behave as in any macOS window, and it dims when the window is inactive.
- **Logo** — while anything is downloading, a ring around it shows overall progress, drawn in the chosen theme and palette gradient and never in an issue colour (Aurora: `--accent` to `--accent-2`; Tape Deck: the palette's amber, `--ring-a`, to `--accent`, since its title bar is `--accent-2`). Only unfinished downloads count. Each gets an equal share of the ring; one whose progress is unknown counts as zero. No ring when nothing is downloading. One click goes Home; a triple-click opens the hidden orb view.
- **Left rail** — one persistent rail, same visual shell, sits below the health strip on every page; its _content_ changes with the active page while the rail's position, width, and row styling stay identical everywhere:
  - **Home** — **Grab** first, then a divider, then the status filters (§4.2.3: All · Downloading · Done · Inactive). Shown from first launch. **Grab** opens the Grab view (§4.2.1); each filter opens the table.
  - **Preferences** — the pane rail (§4.6).
  - **Help** — a section rail (§4.12); each row opens its own page.
  - **About** — the tab rail (§4.8: The Product / The Person). Selecting a rail row updates the app's current page state directly (e.g. `.preferences(.diagnostics)`), so the rail's own selection and the page's content can never drift apart.
- **Health strip** — below the brand row. One small utility-face chip per **issue category**. Every category chip is always visible, healthy or not, and its dot shows the most severe thing it holds.
  - **Issues dialog** — clicking a chip opens a centred dialog listing everything in that category, warnings included. Each entry says in plain words what is wrong and has its action buttons under that text, aligned right. Order: severity first, then newest first.
  - **Healthy** — a healthy chip's dialog says _"No problems found."_ Cooldown and site wording is plain, true for any mix of paused and cooling sites, and free of technical terms.
  - **Actions** live in the dialog (restart the YouTube check, retry a paused site, and so on). While an action runs, its button and the chip show a busy state and cannot be pressed again (static under `prefers-reduced-motion`). A failed action raises an alert with the reason, which opens the Notifications pane, and the issue stays listed.
- **Drop** — the whole window accepts a dragged link on every page. The highlight shows while the link is over it; on the drop the border flashes once (static under `prefers-reduced-motion`) and the app opens Grab and checks the link.
- **Problems** — there is no banner. A new **Blocked** or **Problem** issue raises one untimed alert that opens the Notifications pane (§4.4); when it clears, a new timed alert says so and the earlier one is not changed. Warnings raise no alert.
- **What counts as an issue** — all three: it affects the app or could affect several downloads; it lasts until something changes; the app can detect it. One failed download stays on its row; a one-off event is an alert; a decision is a dialog; advice (such as turning off a VPN) sits inside its issue.

| Level | Meaning | Mark |
| --- | --- | --- |
| Blocked | Affected downloads stop, and waiting on a known timer is not enough | Red stop sign |
| Problem | Something is broken; some downloads may fail or work less well | Orange triangle |
| Warning | Nothing is broken, or the app is already recovering | Yellow information circle |
| Healthy | Nothing to report | Green check |

Each level differs in shape and colour. Its colours are their own tokens, apart from the palette accent. A chip shows its most severe level; the dialog lists each affected site separately.

| Chip | Title | Sentence | Level | Action |
| --- | --- | --- | --- | --- |
| Connection | You're offline | Downloads continue when you're back online. | Blocked | Check again |
| Connection | _Site_ is paused | _Site_ keeps limiting requests. Try again later, or turn off your VPN. | Blocked | Retry now |
| Connection | _Site_ is cooling down | Downloads from _Site_ resume in 4:29 (a live countdown). | Warning | none |
| Connection | _Site_ downloads run one at a time | This helps avoid more limits. | Warning | none |
| Sign-in | MediaGrabber can't read your _Browser_ sign-in | Allow access in System Settings, then try again. | Problem | Open System Settings |
| Sign-in | No _Browser_ profile found | Choose another browser to use its sign-in. | Problem | Choose browser |
| Tools | This copy of MediaGrabber is damaged | See below | Blocked or Problem | Download again |
| Tools | YouTube check stopped | Some YouTube downloads may fail or be lower quality. | Problem | Restart |
| Tools | MediaGrabber can't update itself here | Move it to get the updates that keep downloads working. Your downloads stay where they are. | Warning | Move to Applications |
| Tools | A new version is ready | MediaGrabber _1.4_ is ready to install. | Warning | View update |
| Tools | YouTube check restarting | It stopped unexpectedly and is starting again. | Warning | none |
| Storage | Disk is full | Free some space so downloads can continue. | Blocked | Show folder |
| Storage | Can't save to _Folder_ | The folder is missing or locked. Choose another folder. | Blocked | Choose folder |
| Storage | _The download list_ couldn't be saved | MediaGrabber couldn't write to its own data, so recent changes may be lost if it quits. Try again. | Problem | Try again |

When an unreadable list could not be copied, Storage lists a Problem titled _The download list isn't being saved_, with the sentence _"Move the old file, then reopen MediaGrabber."_ and **Show file**; there is no Try again, as it could not work.

Until the first check has run, a chip shows a neutral busy state and cannot be pressed.

The title is the alert text; the sentence is shown in the chip dialog. A damaged copy is one issue, however many parts are missing: Blocked when the downloader or main media tool is missing, otherwise Problem. Its sentence is at most two short ones: what is missing and what that means. The dialog's Download again button is the action, so the sentence does not repeat it: "The downloader and the YouTube check are missing. Downloads can't start."; only the YouTube check: "The YouTube check is missing. YouTube downloads may fail."; only the file checker: "The file checker is missing. Finished files can't be checked." Every missing part is named, in this order: the downloader, the media tools, the file checker, the YouTube check ("The media tools are missing. Downloads can't start."). When only the file checker and the YouTube check are missing, the second sentence is "Finished files can't be checked, and YouTube downloads may fail." The subject of the last title is the list, the history or the column layout, as the code names it today. Its cause-specific wording is a separate ticket (mg-256).

### 4.2 Home

Behavioural contract in spec §5.3. Home has two views, chosen on the rail: the **Grab view**, where links are added, and the **table views**, one per status filter (the Downloads table and the playlist group). Home opens on the Grab view.

#### 4.2.1 States

- **Grab view** — one centred column beside the rail: the orb (§4.2.5), the headline “One link in. One file out.” as its message, and the paste field. There is no line above the headline. While a link is checked the orb searches. After a successful check the orb is hidden and the runway appears under the field. After **Grab** the view stays, with the field cleared for the next link.
- **First run, no download ever made:** the Grab view also shows a **horizontal numbered strip** (“Paste a link · Pick a format · Press Grab”) at the bottom of the column.
- **First-run hint:** “You can also drag a link in.” Sharing from other apps is left to the Share tip.
- **After the first Grab:** the strip is gone permanently.
- **Table views** — the Downloads table with its toolbar, using the full height. There is no paste field or runway.
- **Adding from a table view** — ⌘V outside a text field, or dragging a link onto the window, opens the Grab view and checks the link. There is no separate add button.
- **Other incoming links** — a link sent on purpose (Share, the Services menu or an app link) opens the Grab view and checks it, from any page. A detected copied link never changes the view: away from the Grab view it raises an alert with a button that opens it. While Home is busy checking or grabbing a link, a link sent on purpose raises the same kind of alert and leaves the current link alone. The alert’s **Grab** button opens the Grab view and starts checking that link.
- **Table emptied later** (user removed every row): the empty-table state of §4.2.5. The strip does **not** return; it is first-run-only.

#### 4.2.5 The oracle orb: empty and welcome states

The orb holds everything: "whatever you need". A large animated 3D orb appears on empty tables, first launch and onboarding, each with a message and, where useful, actions.

- **Colours** — the orb follows the chosen palette; highlights and cloud greys stay neutral.
- **Styles** — Aurora: glass, slow inner light, glowing rim. Tape Deck: thick ink outline, flat colour, dot shading, hard shadow, sparkles, motion stepped at 12 frames per second.
- **Contents** — many different media symbols floating at different depths inside, behind the glass; two rings and small lights circle it.
- **Pointer** — it turns and leans towards the pointer in true 3D, tracked across the whole surrounding area.
- **Quiet** — still under Reduce Motion; hidden from VoiceOver, which reads the message; animation stops while the window is not visible.
- **Table headings** show only when column filters cause the empty result.
- **Empty rail views** share one layout: orb, heading, message and one button, with no paste field or Columns button row. **Grab a link** opens the Grab view. A view emptied by column filters keeps the table headings and offers **Clear filters** instead.

| View | Heading | Message | Button |
| --- | --- | --- | --- |
| All | No downloads yet | Everything you grab is listed here. | Grab a link |
| Downloading | Nothing is downloading | Downloads in progress show up here. | Grab a link |
| Done | Nothing saved yet | Finished downloads show up here. | Grab a link |
| Inactive | Nothing needs attention | Failed and cancelled downloads show up here. | Grab a link |
| Filtered | No downloads match | Your column filters hide every download here. | Clear filters |

| Mood | Meaning | Shown on |
| --- | --- | --- |
| Waiting | Give me a link | The Grab view, onboarding, no downloads at all |
| Resting | Nothing here right now | Empty Downloading, Done and Inactive views |
| Clouded | Something is in the way | Filters matching nothing; a failed link check, failed or damaged-copy onboarding or being offline while the large orb is visible |
| Searching | Working on it | Checking a link in the Grab view; the onboarding test run. The inside, symbols and rings speed up and a bright point sweeps the rings |
| Link dragged over | Ready to catch it | Any screen with the large orb, during the drag |

When more than one applies: Link dragged over, then Searching, then Clouded, then Waiting or Resting.

#### 4.2.2 Paste field + runway _(the hero)_

The "resolve link & arm Grab" pattern.

- **Field** — full-width card (`--panel`). Rounded on all corners. Holds the pasted URL, which stays visible after a check, with a clear button at its right end. After a successful check, a second line shows the page picture, `✓ <title>` (or `✓ "<playlist>" · N items`) and, under the title, the file details. On a failed check: `--danger` text with the reason, inside the same card below the input, with **Try again** only when retrying could help.
- **Passcode** — when a check needs one, the passcode dialog (§4.9) opens by itself. **Cancel** leaves the reason in the field card, with **Enter passcode**, an app button aligned with that text, to open it again.
- **Dragging a link** over the window shows a drop highlight in the accent colour at the card radius. Every page accepts it, not only Home; dropping flashes the border once and opens Grab, where the orb catches the link (§4.1).
- **Share tip** — says "from any app" and may wrap to two lines.
- **No YouTube check prompt** — Home shows no separate suggestion, and a failed check offers no setup action. The YouTube check ships with the app and has no setup anywhere; the health chip reports a problem with it (§4.1).
- **Details before Grab** — the page picture beside the title; the file name this grab will write, saying when it is already in the folder; and the approximate size and length for the current choice.
- **Runway** — **hidden until a pasted link resolves.** When shown, it is a **separate full-width card** (`--panel-hi`) below the field, with `--sp-3` gap between the two — not a shared border. Rounded on all corners. **Always one row.** Each choice carries an icon inside its control. Type is a narrow fixed-width dropdown showing only its icon; Format, Language and Save to take equal shares of the remaining width, whatever their text, and show a cut-off value in full on hover; Grab takes the compact button width (§3.5). At narrow widths Format, Language and Save to drop their icons. The pickers' shares are the exception to §3.5. The choices:
  - `Type` — `SkinnedPicker` (§4.11) — Video / Audio; seeded from last-used or Preferences
  - `Format` — contextual: `SkinnedPicker` (§4.11) quality rungs this probe actually offers (video), or `SkinnedPicker` `M4A` / `MP3` (audio); seeded from last-used or Preferences
  - `Language` — `SkinnedPicker` of this probe's audio tracks; always filled (last pick if offered, else Preferences YouTube-default / Original policy, else YouTube's default track). Shown for Video and Audio.
  - `Save to` — `SkinnedPicker`: default folder, last-used (if distinct), "Choose…" for a new folder. Every new link starts on the default folder — never renders unfilled.
  - _(playlist only)_ no extra slot — item selection happens in the picker modal (§4.3)
  - The slots use `SkinnedSegment` / `SkinnedPicker`, not the native `Menu`.
- **Grab button** — at the end of the runway, past a divider. Type, Format, Language, and Save-to are always pre-filled; the user may change any of them before Grab. Label: `Grab` (single item) / `Grab all N` / `Add N` (after picker). Theme fill: Tape Deck `--go` solid; Aurora `--go-fill` gradient. The button carries the grab glyph before its label.

#### 4.2.3 Downloads table

One table, newest at top. One **row per video** (a playlist contributes N rows, grouped — §4.2.4). Product contract for status / rail / actions: `docs/job-status-and-actions.md`.

**Layout:** the shared **left rail** (§4.1) + table body (not top filter chips), with no paste field above it.

- **Rail** — `All · Downloading · Done · Inactive`, each with its icon before the name. Inactive shows a count badge when > 0 (failed + cancelled). Every rail count caps at 99 and reads `99+` from 100, in the full and the icon-only rail alike; in the icon-only rail the badge starts at the icon's centre and grows rightward. Mapping: Downloading = probing, running, queued, paused, waitingForNetwork, cooldown, awaitingNameChoice; Done = completed; Inactive = failed, cancelled.
- **`⊞ Columns` button** — opens a list of columns in the current order, each with a checkbox. Rows can be reordered there by dragging or by keyboard. **Reset columns** sits at the bottom (Preferences → Advanced keeps its own reset).
- **Hidden rows** — while any column filter is active, the Columns-button row shows how many rows are shown (such as "2 of 40 shown") and **Clear filters**, beside any selection actions.

**Columns:** one active sort at a time. Clicking a column's name cycles ascending → descending → off; there is no separate sort button. Only the sorted column shows an arrow (sort-asc or sort-desc, §3.4) beside a brighter name; any other sortable name shows a faint arrow on hover. The normal order is newest first (by **Added at**, hidden or not), and turning a sort off returns to it. **Status** kept but **hidden by default** (rail is the everyday filter); labels are the ten `JobState`s 1:1 (plain aliases). Detail → Remark.

| Column | Default | Hideable | Reorderable | Sort | Filter |
| --- | --- | --- | --- | --- | --- |
| Title | ✓ visible | no | **no (pinned first)** | yes | yes (text) |
| Status | hidden | yes | yes | yes | yes (checklist) |
| Progress | ✓ visible | yes | yes | yes | — |
| Speed | ✓ visible | yes | yes | no | — |
| ETA | ✓ visible | yes | yes | yes | — |
| Type | hidden | yes | yes | yes | yes (checklist — Audio / Video) |
| Quality | ✓ visible | yes | yes | yes | yes (checklist — 1080p / 720p / … / m4a / mp3) |
| Size | ✓ visible | yes | yes | yes | — |
| Site | hidden | yes | yes | yes | yes (checklist) |
| Remark | hidden | yes | yes | no | — |
| Added at | hidden | yes | yes | yes | — |
| Finished at | hidden | yes | yes | yes | — |
| Duration | hidden | yes | yes | yes | — |
| Destination | hidden | yes | yes | yes | yes (checklist) |
| Attempt | hidden | yes | yes | yes | — |
| Client used | hidden | yes | yes | yes | yes (checklist) |
| **Actions** | ✓ visible | **no** | **no (pinned last)** | — | — |

- **Column headers are draggable** to reorder, except Title (pinned first, after the checkbox) and Actions (pinned last). Neither shows a grip.
- **Fixed while scrolling sideways:** the checkbox and Title at the left and Actions at the right; the other columns scroll between them. In a narrow window Title keeps a minimum width (260pt), so the table scrolls sideways instead of squeezing it.
- **Hiding a column** clears its filter and any sort chosen on it. The default Added at order is not cleared.
- **Dragging rows** changes only the view, until the app closes; it does not change download order. It asks to clear sorting only when a sort has been chosen.
- Quality sorts by resolution, not as text.
- **Re-ordering:** live numbers refresh twice a second. A Progress or ETA sort re-orders every 3 seconds; other sorts follow a change as it happens. A click, an added or removed download and a state change re-order at once. Speed and Remark do not sort.
- Column order, visibility, **widths**, and the active sort column + direction **persist** as a `ColumnConfig`; filters are cleared when the app reopens. They are held in `columns.json` (separate from `Preferences`; see spec §4). Checkbox column is not a `ColumnID` — fixed width, not in `columnWidths`.
- A column whose data source is not yet populated (`Attempt`, `Client used`) shows an em-dash and still sorts; a checklist filter with only a "(none)" option is allowed.
- Nil values always sort **last**, regardless of direction.
- There is **no "Playlist" column** — a playlist's membership is shown by the playlist row + indented child rows + spine (§4.2.4), not a column.
- No per-row expansion. No detail view. The Actions column remains the primary per-row interaction model and stays visible while a multi-select is active.
- **Default columns fit** the default window without sideways scrolling, with full headings and values.
- **Selection column** (leading, fixed width, not a `ColumnID`) + ⌘-click / Shift-click over visible child order; header checkbox selects all currently visible children.
- **Selection actions** use the Columns-button row, so table rows never move: `N selected`, then icon buttons in fixed slots, grouped by dividers: Pause, Resume, Cancel · Restart · Remove, each enabled when any selected row offers it (per `job-status-and-actions.md` §8) and greyed otherwise, then **Clear** as text. Force start (only when exactly one selected row offers it) and Restart with sign-in take a slot only while a selected row offers them. Reveal, Open, Log and Enter passcode act on one video, so the bar never shows them. Shown only while rows are selected. Not a floating footer.
- **Grid substrate:** AppKit draws headers and body cells with shared palette / type / spacing tokens (`DownloadsGridTokens`). SwiftUI owns shell outside the grid (rail, batch bar, Columns menu). Do not default to `NSHostingView` per cell.

**Headers and filters:** header cells show a drag grip (not on Title), a filter button and resize dividers; resizing shows no width readout. A column with an active filter has the same bright name as a sorted one and its filter button filled with `--accent`; the two states differ only in which icon is on (sort arrow, filled filter button), and a column can show both. A filter popover opens against its own header, uses the theme, updates its checkmarks while open and has a clear action for that column, labelled **Clear filter**. The Title filter is a search box. The Destination filter matches the folder name it lists. Esc clears the selection. **Restart** is offered on every failed row.

**Status and progress:** status labels and progress bars use the state colours; failure text is a plain sentence with a next step, shown on hover and keyboard focus, with the downloader's raw text only in the row's Log action; countdowns tick. One problem has one sentence: the paste field, the row and its notification say the same words, whatever the site, VPN or sign-in setting. It names no site and ends "try again", not with a button's name. The sentences are listed in [copy-audit.md](copy-audit.md#failure-sentences).

**Cell treatments:**

- _Title_ — in order: status icon, page picture (on by default, hideable from the Columns menu, where its row sits under Title and cannot be reordered), title, and a Video or Audio icon. The status icon differs in shape and colour per status, names it on hover and to VoiceOver, and is the motif spinner on an actively-downloading row; a row with no title yet shows its link; playlist children indented with the spine connector (§4.2.4); full title as hover tooltip when truncated. A row waiting for a name choice shows the warning level mark as its status icon.
- _Status icon_ — hovering or focusing it names the status, followed by the short detail when there is one (_Cooling down · Try again in 1:00_); on a failed row it gives the reason instead.
- _Remark_ (optional column / hover+focus) — queue `#N`, backoff / host rate, failure reason sentence — never invents a second status vocabulary.
- _Status_ (optional column) — plain 1:1 label only; never free text.
- _Progress_ — thin bar on every unfinished row that has made progress and can continue: `--bar-fill` while downloading, grey when not moving (paused, waiting for network, cooling down, waiting for a name choice, queued again). Blank otherwise, failed and cancelled rows included.
- _Speed_, _ETA_ — utility face, `--dim`; blank on non-running rows.
- _Type_ — `Audio` / `Video`. _Quality_ — what was actually downloaded (`1080p` … or `m4a` / `mp3`), never the requested value or an arrow; a dash until it is known. Both `--dim`.
- _Size_ — known total; `--dim`; em-dash until known.
- _Site_ — utility face, `--dim`.
- _Actions_ — one three-dot button per row, opening a toolbar of icon buttons (glyphs per §3.4) in fixed slots, grouped by dividers: Pause, Resume, Cancel · Restart, Restart with sign-in, Enter passcode, Choose file name · Force start · Reveal, Open, Log · Remove. It holds every video-level action in `job-status-and-actions.md`; those not offered in the current state are greyed. A caption line under the icons names the hovered or focused action at once and, for a greyed one, says why. Remove takes the danger colour. The row whose toolbar is open is highlighted, its three-dot button included.

#### 4.2.4 Playlist group in the table

- **Playlist row** — an ordinary row above the playlist's videos: same height, columns, weight and background as any other. In order: a three-state checkbox; a disclosure caret where a video has its status icon (collapses/expands the group); the page picture; the playlist name; a progress bar in Progress; the count _N of M done_, or _N of M · K failed_ when any failed; and the three-dot button, opening the same toolbar and caption line as a video row with the group-level actions (Pause all · Restart failed · Cancel all — see `job-status-and-actions.md` §3b), each enabled or disabled by what the videos allow. Video rows inside keep their own video-level toolbar. Hovering the count lists the total and the done, failed, cancelled and in-progress counts with zeros hidden. Show the group when any child matches the selected rail.
- The count uses the space of Speed and ETA, which a playlist has no value for. If they are apart or one is hidden it takes the first shown and truncates; if both are hidden it is on the name's hover.
- **Child rows** — the playlist's videos, indented. A single **continuous vertical spine** runs down the left at the indent position. Each child has a short horizontal connector from the spine to its content.
- **Row divider lines between children start _after_ the spine** (indented to align with content) — they never cross it, so the spine reads as one unbroken line.
- **Collapsed** — children hidden; the playlist row remains.
- This is a grouping row, not a detail view. Nothing expands per video.

### 4.3 Playlist picker (modal)

Opens from **Grab all N**, after the choices on Home are set, and **before** any rows are added. It never opens on its own.

- **Header** — "Choose videos to download" + `<playlist> · <site> · by <uploader> · N items`.
- **Banner** (when this playlist is already in the queue) — "This playlist is already in your queue."
- **Tools row** — `Select all` / `Select none` buttons; a filter-in-playlist text field (right). While a filter is active they read `Select all shown` / `Select none shown` and change only the shown videos.
- **List** — scrollable, one row per video: checkbox · thumbnail · title (truncates) · duration · approximate size when known · optional **In queue** / **Already saved**. Whole row toggles.
- **Card** — 560pt wide; rows are flat, separated by hairlines.
- **Files already in the folder** — a video whose file is already in the chosen folder reads **File here**. When a checked video is marked, a row above the list reads _"Files already here"_ with a segment: **Keep both** (default) · **Replace** · **Skip**. It sets every marked video. A filename format that needs the channel or date marks nothing, since the playlist list does not carry them; clashes are then asked during the download.
- **Defaults** — all checked except warned rows (those start unchecked). Select all can still check them. Checks are not remembered the next open.
- **Footer** — the count line takes the full width, with `Cancel` · `Add M` right-aligned on the row below. The line is live: `M of N selected · K already in queue · ≈ H:MM:SS` (sum of known durations among checked; omit K when 0), plus the total approximate size of checked videos when known, and `S shown` while filtering. `Add M` is primary and disabled at 0. Never an invented size.
- Only checked videos become table rows (as the group in §4.2.4). Unchecked are not added and not remembered.

### 4.4 Alerts

An alert is a one-off event. It has two homes: a popup at the bottom right, and the floating **Notifications pane**.

- **Popup** — bottom right, sliding in from the right and stacked, **newest on top**. 360pt wide: the text, one line in a timed alert and wrapped in full in an untimed one, with an optional action under it, right-aligned; every alert can be closed by hand. At most three show at once; an untimed alert pushed out by newer ones returns when a slot frees, and a timed alert's time starts when it is shown. Every alert sits 16pt from the window's right edge, whatever its length.
- **Notifications pane** — a floating card over the right side of the window, 400pt wide, 16pt from the top, right and bottom edges; the page behind keeps its place. The title bar's **Notifications** bell opens and closes it (§4.1), and a close button inside hides it; it never changes the page. Its head has the title, a count line (`N kept`), **Clear all** and the close button; with nothing kept there is no count line and no Clear all. Rows are split by hairlines, newest first: the level mark, the text with when it happened under it, and the action button at the right on the same line. The list scrolls under the head. Empty, it uses the oracle orb (§4.2.5) with **No notifications**.
- **No read state** — alerts are not marked read or unread. They are kept in memory until **Clear all** or until the app quits; a relaunch starts empty and nothing is saved.
- **Bell badge** — a count of the alerts the pane holds, in the worst level among them (Blocked, then Problem) or neutral when none is a problem; none when empty. Counts cap at 99 and read `99+` from 100.
- **Which alerts open the pane** — important ones, those that need attention: a new Blocked or Problem issue, a failed download, a playlist summary with failures, an unreadable download list, and a failed fix from a chip's dialog. The pane opens by itself with the new alert on top; the alert is not also shown as a popup.
- **Which alerts only pop up** — a saved download, a playlist summary with no failures, a cleared problem, the "limit still settling" notice and the confirmation that a report was copied, the result of Test sign-in, a refused proxy address, a detected link (`Link detected: <link>` + **Grab**, from a copied link away from the Grab view or a link sent on purpose while Home is busy), the prompt to pick a browser for a sign-in retry and the notice that macOS blocks notifications. They are timed and join the pane's list and the bell's count without opening it. While the pane is open they go straight into its list instead of popping up.
- **Leaving** — a closed or expired popup stays in the pane until **Clear all**.
- **Issue alerts** carry **View**, which opens that chip's dialog, never the issue's own fix: an alert is not edited when the issue clears, so a fix button on it could be stale. A failed download's alert carries **Restart**.
- **Level mark** — each alert starts with the mark of §4.1: the issue's level, a Problem mark for a failed download, a Warning mark for a notice, or the Healthy check for a cleared problem and a saved download.
- **Timed** alerts leave the screen after about 4s. **Untimed** alerts stay on screen until closed by hand; both stay in the pane. When the download page cannot be opened, the alert reads _"Couldn't open the download page."_ with **Copy link** and is untimed.
- A playlist raises one summary alert and one summary notification, not one per video. VoiceOver announces each new alert once.
- **Unreadable download list** — its alert is untimed, with **Show copy** or **Show file**. When no copy could be made, Storage also lists a Problem while changes go unsaved.
- **Failed saves** — a Storage Problem with **Try again** and its alert; there is no separate dialog. The wording names the true cause and place: the list, history and column layout are kept in the app's data, not the download folder.
- **Questions are not alerts** — anything that needs an answer stays a centred dialog (§4.9).
- **Fire for:** a saved download (`<title> saved` + `Reveal`, timed), a failed download (`Couldn't save <title>` + `Restart`, untimed), a playlist summary (`<playlist>: N videos saved` + `Reveal`, timed, when none failed), a failed fix from a chip's dialog (the reason), a new Blocked or Problem issue, and again when it clears (untimed on the way in, timed on the way out; §4.1). Warnings raise none. A row also keeps its own reason and the Inactive rail badge.
- **Native notifications** — while the app is in the **background**, macOS notifies for each new Blocked or Problem issue, each saved download, each failed download and each download that starts waiting for a file name (_"A download needs a choice"_); a playlist sends one summary. A click opens that chip's dialog or reveals the file. The **Notify in the background** switch in Preferences → Downloads turns them all off. When macOS has turned notifications off for the app, the first notification of a launch that cannot be sent raises a timed Warning alert, _"macOS is blocking MediaGrabber's notifications."_, with **Open System Settings**. A cleared problem and a failed fix do not notify natively. In the foreground the same events are in-app alerts only.

### 4.5 Onboarding

A full-window takeover with no navigation, health chips or rail. The downloader, media tools and YouTube check ship inside the app, so there is nothing to install.

**Layout:** the large oracle orb (§4.2.5) centred, then a headline, one status line and the buttons. There is no step list.

**When it appears:** on every fresh install, and again whenever a required tool is missing. The test run (a check of a known video) starts by itself.

| State | Orb | Content |
| --- | --- | --- |
| Testing | Searching | Status says the app is being checked. **Continue** is disabled. |
| Passed | Waiting | Status says everything works. **Continue**. |
| Test failed | Clouded | One of two reasons, below. **Try again** and **Continue anyway**. A retry returns to Testing. |
| Damaged copy | Clouded | Says this copy of the app is damaged and points to the download page. Shows the version installed before the current one, if there was one. **Download again** and **Check again**. First-time users have no way into Home. |

**Returning users** (a required tool went missing after onboarding was finished) see repair wording, with no first-run label. With a damaged copy they can also open Home, where their list and history stay available, downloading is blocked and the Tools chip (§4.1) shows why.

| State | Headline | Status line |
| --- | --- | --- |
| Testing | Welcome to MediaGrabber | Checking that the app works… |
| Passed | You're all set | MediaGrabber is ready. |
| Test failed, Mac offline | The check didn't pass | You're offline. Connect to the internet and try again. |
| Test failed, any other reason | The check didn't pass | MediaGrabber couldn't finish the check. Try again, or continue anyway. |
| Damaged copy, first time | This copy is damaged | Download a fresh copy from the download page. |
| Damaged copy, returning | MediaGrabber needs repair | Download a fresh copy. Your list is safe. |

The status area is always two lines tall, with one line spacing, so the headline and buttons stay in place from state to state. In both failure messages each sentence is on its own line; the earlier-version line is the second line of the same text.

When an earlier version is known, a second line reads “You had version _X_ before this one.” The returning user's button into Home reads **Open Home**.

When a returning user presses **Check again**, the repair screen stays: the orb searches, the status line reads “Checking…” and the buttons are disabled. If the copy is fine, Home opens; if not, the repair wording returns.

Wording is plain: no tool names, commands or terminal output. The screen never mentions the test video; the privacy page covers it.

---

### 4.6 Preferences

- In-app page (nav item). Not a separate macOS Settings window.
- **Fixed window height.** The left rail (the app chrome's shared rail, §4.1) never scrolls (the window is tall enough for every rail item). The right pane scrolls independently — the pane's title, sub, and rule stay fixed above that scroll region; only the rows below them scroll, with their own bottom padding so the last row never sits flush against the window edge.
- **Left rail content** — group captions, each item highlighted when selected. There is no YouTube group.
  - **General:** Downloads · Appearance
  - **Network & sign-in:** Network · Sign-in & cookies
  - **System:** Updates · Licenses · Advanced · Diagnostics
- **Right pane** — the selected pane: title 20 / heavy in `--headline` with a rule under it, a one-line `--dim` sub above the rule, then groups. The pane's title, sub and rule stay fixed; the groups scroll below them.
- **Group** — title (13, semibold, `--text`), one `--dim` 12pt line, then one card (`--panel`, `--hair` border, `cardRadius`) of rows. The title is shown only when a pane has two or more groups; the line is optional. Groups follow the pane's topic, never the kind of control.
- **Row** — one height (`--prefs-row-h`, 52pt) in the card: a 30pt icon tile, the label only (13, semibold, single line, no helper text), and one control column `--prefs-control-w` (240pt) on the right. Every control fills the column: picker, segment, stepper, text field, button and the swatches. Explanations live in the group line, never as a second line under the label or a line under the row.
- **On/Off** — a setting that is on or off is a two-option segment `On | Off` filling the column. There is no switch control in Preferences.
- **Facts** — read-only values (versions, health) are plain right-aligned text in the column, `--dim`, with a state mark at the end when the value has a level. A fact is not a control and is never boxed.
- **Actions** — a button fills the column on its row. Its label names what it does, or the version it acts on (**Update to 2025.12.01**, **Read MIT**). A result or warning for the row is an alert, never a line under the row. A destructive action uses the destructive button. A page-level action (**Run check**) sits in the pane header.
- **Typed values** — a field fills the column. Text that is always the same (`KB/s`, `.%(ext)s`) sits after the input as a read-only part inside the same box, set apart by a divider and a tinted background. A bad value marks the field with a `--danger` border and an alert says why; the last valid value is kept. A row never carries a result or warning line, and the result of a button (Test sign-in) arrives as an alert.
- **Icons** — placeholders from the shared sprite until the icon set lands (mg-010).
- The window keeps its size; the pane scrolls, and rows span the full pane width.
- Diagnostics is a rail item here, not a top-level nav destination (§4.1) — it is a status/support tool a small share of users open, not a page most users need regularly.

Rows per pane (control → backing field on `Preferences`, unless noted). A row has no helper text: the only explanations are the group lines the table names, and a `toggle` is an On/Off segment.

**Downloads** — sub _"Defaults for new downloads. Change any of these per download on the Home screen."_

| Group | Label | Control | Backs |
| --- | --- | --- | --- |
| Downloading (line: _"Simultaneous downloads drop on their own if a site rate-limits you. Some failures aren't retried."_) | Downloads folder | folder button `~/Downloads`, no chevron → `NSOpenPanel` | `defaultDownloadFolder` |
| Downloading | Simultaneous downloads | stepper 1–6 | `maxConcurrentDownloads` |
| Downloading | Automatic retries | stepper 1–5 | `maxAutoRetries` |
| Downloading | Clipboard detection | On/Off segment | `detectClipboardLinks` |
| Downloading | Keep unfinished files | `SkinnedPicker` — 7 days / 15 days / 30 days / 90 days / Never, 30 days by default | `unfinishedFileRetentionDays` (0 = Never) |
| Format (line: _"Video falls back to the highest quality available if the exact height isn't offered."_) | Media type | `SkinnedSegment` — Last used / Video / Audio | `defaultMediaType` |
| Format | Video quality | `SkinnedPicker` — Last used / 2160p / 1440p / 1080p / 720p / 480p / Best available | `defaultVideoHeight` (`Int.max` = Best) |
| Format | Audio language | `SkinnedPicker` — Last used / YouTube default / Original | `defaultAudioLanguagePolicy` |
| Format | Audio format | `SkinnedSegment` — Last used / M4A / MP3 | `defaultAudioFormat` |
| Format | Filename format | `SkinnedPicker` — Title / Title – channel / Date – title / Custom… | `filenameTemplate` |
| Notifications (line: _"Tell me when a download finishes or fails, or an issue needs attention, while MediaGrabber is in the background."_) | Notify in the background | On/Off segment, On by default | `notifyInBackground` |
| After downloading | Open on double-click | On/Off segment, Off by default | not built yet |
| After downloading | Video player | `SkinnedPicker`, starts as the Mac's default app | not built yet |
| After downloading | Audio player | `SkinnedPicker`, starts as the Mac's default app | not built yet |

**Last used** is the starting value of Media type, Video quality, Audio language and Audio format: a new link starts from your previous Grab. Choosing a fixed value makes every new link start from it. With nothing grabbed yet, Last used means Video, Best available, YouTube default and M4A. The Downloads folder has no Last used: every new link starts from it.

**Filename format → Custom…** has buttons that insert title, channel and date, and shows an example filename. An invalid format shows an error and the last valid one is kept. A format is valid only if every field in it can be previewed accurately, it has the title or the video ID, it ends in `.%(ext)s`, and it has no leading `/` and no `..`. Subfolders are allowed. The example matches the name the file is saved with.

When the new **Simultaneous downloads** value is below the live running count, a timed warning alert says `<count> still running; the new limit applies as they finish.` The row carries no note of its own (§4.4).

**Appearance** — sub _"Pick a look. Theme sets the personality; palette sets the colours."_

| Group | Label | Control | Backs |
| --- | --- | --- | --- |
| none | Theme | `SkinnedSegment` — Aurora / Tape Deck | `theme` |
| none | Palette | 3 split-fill swatches sharing the column width (`--btn-h-compact` tall, no names; the name is the accessible label; selected has a 2pt `--accent` outline at 2pt offset) for the selected theme | `palette` |

Changing Theme resets `palette` to that theme's default. Both controls apply live.

**Network** — sub _"Applied to new downloads."_

| Group | Label | Control | Backs |
| --- | --- | --- | --- |
| none | Proxy server | text field, blank for none; an invalid address marks the field with a `--danger` border, raises an alert saying why, and keeps the last valid one | `proxyURL` |
| none | Force IPv4 | On/Off segment | `forceIPv4` |
| none | Limit download speed | On/Off segment; applies to each download separately | `speedLimitKBps` (0 = off) |
| none | Speed limit | typed number field with a read-only `KB/s` suffix; disabled (45% opacity) while the limit is Off | `speedLimitKBps` |

**Sign-in & cookies** — sub _"Sign in to reach private or age-restricted videos on sites that need it."_ "A browser is chosen" below means **Browser** is not None.

| Group | Label | Control | Backs |
| --- | --- | --- | --- |
| none | Browser | `SkinnedPicker` — None / Safari / Chrome / Brave / Microsoft Edge / Firefox | `cookiesFromBrowser` |
| none | Use sign-in for | `SkinnedSegment` — All sites / Only these sites. Shown when a browser is chosen. | `signInScope` |
| none | Firefox profile | `SkinnedPicker`, caption "Profile". Shown for Firefox with two or more profiles. With exactly one or none, there is no row; no profile at all is a Problem on the Sign-in chip (§4.1). | `cookiesFromBrowser` |
| Sites (line: _"Sign-in is used only for these sites."_) | each listed site | skinned button **Remove**. Shown with Only these sites. | `signInSites` |
| _browser name_ access (line: the tip below) | Full Disk Access | Shown for Safari when its data container exists. Granted: a button-sized box with a hairline border and no fill, reading _"Granted"_. Denied: skinned button **Open System Settings**. | — |
| _browser name_ access | Test sign-in | skinned button **Test sign-in**, reading **Testing…** and disabled while it runs; the result arrives as a timed alert, a Healthy check on success and a Warning mark on failure | — |
| _browser name_ access | Cookie access for _browser name_ | skinned button **Learn more** with the open icon after it | — |

With **Only these sites** selected, the listed sites appear under the segment, each with a skinned **Remove** button (`signInSites`). An empty list shows _"Cookies go nowhere until you add a site."_

A chosen browser that is not installed is a Problem on the Sign-in chip (§4.1), not a row. When a download is waiting for a sign-in retry and no browser is chosen, a timed Warning alert says _"Pick a browser to retry "<title>" with your sign-in."_; "this download" stands in for a missing title.

When a browser is chosen, a `--dim` group line carries this tip: _"For the most reliable results, use a browser profile that's signed in to the site and keep it closed while downloading."_

**Updates** — sub _"Check for a newer version of MediaGrabber."_ The downloader and media tools ship inside the app at a pinned version and never update on their own, so only the app has an update.

| Group | Label | Control | Notes |
| --- | --- | --- | --- |
| Version | MediaGrabber | read-only version with a button beside it, inside one control | the button reads **Check** when current; with an update found the version reads `1.0.0 → 1.4` and the button reads **Update** (§4.9). |
| Automatic updates | Check for updates automatically | On/Off (`autoCheckAppUpdates`) | looks for a newer release once a day |

The versions of the downloader and media tools are not shown in the app; the app's version fixes them, and nothing offers to update them.

**Licenses** — sub _"What MediaGrabber is made of."_

| Group | Label | Control | Opens |
| --- | --- | --- | --- |
| none | MediaGrabber | button **Read MIT-licensed** | the app's own license, bundled |
| none | yt-dlp | button **Read Unlicense** | `yt-dlp.txt` |
| none | FFmpeg | button **Read LGPL 2.1 or later** | `ffmpeg.txt` |
| none | LAME | button **Read LGPL 2.1 or later** | `lame.txt` |
| none | Node | button **Read MIT** | `node.txt` |
| none | YouTube check helper | button **Read GPL 3.0 only** | `shield.txt` |
| none | Sparkle | button **Read MIT** | `sparkle.txt` |

**Advanced** — sub _"Reset options or remove MediaGrabber. Your downloaded files stay."_

| Group | Label | Control | Action |
| --- | --- | --- | --- |
| App data | App data | button **Show in Finder** | reveal `~/Library/Application Support/MediaGrabber` |
| Reset (line: _"These don't touch your downloaded files."_) | Reset columns | button **Reset columns** | `columnConfig = .default` |
| Reset | Reset settings | button **Reset settings…** (`--danger`), confirmation dialog | `Preferences.resetToDefaults()` |
| Remove (line: _"Removes MediaGrabber and its list. You keep your files."_) | Uninstall MediaGrabber | button **Uninstall…** (`--danger`), confirmation dialog (§4.9) | `AppModel.uninstall()` |

**Read** opens the bundled licence text in a dialog (§4.9): an info icon and the part's name as title, the licence name, the text in a scrolling body, then **Project page** (opens the project in the browser) and a filled **Close**. The same long-text dialog serves the Privacy statement (§4.8).

New `Preferences` fields this section introduces: `detectClipboardLinks: Bool` (default true), `proxyURL: String?`, `forceIPv4: Bool` (default false), `speedLimitKBps: Int` (default 0, clamped 0…100000), `lastVideoHeight: Int?`, `lastMediaType: MediaType?`, `lastAudioFormat: AudioFormat?`, `notifyInBackground: Bool` (default true).

### 4.7 Diagnostics

- A Preferences pane (§4.6, System group), not a top-level page. **Run check** sits in the pane header, beside the title.
- Four groups. **Health** shows plain rows, with a state mark where a value has a level: MediaGrabber (its version, no mark), Last check, Downloader, Media tools, YouTube check, Browser sign-in, Connection and Slowdowns. Only MediaGrabber shows a version; the downloader and media tools show a state, because their versions are fixed by the app's version and would mean nothing to most users.
- **Technical details** is a closed section with the line _"Always included in the copied report."_ Its rows keep the exact terms: the helper port, the client order and the detected client. Each fact appears once, so the browser is named only in the Health row.
- **Report** (line _"Copy the details, or send them."_) holds three rows, each a standard button repeating its row label: **Copy report**, **Share diagnostic bundle** and **Report a problem**, which opens the online report form. They carry equal visual weight.
- **Logs** (line _"More detail for troubleshooting."_) holds **Log files** with **Show in Finder** (`~/Library/Logs/MediaGrabber`) and **Verbose logging** (`verboseLogging`) as On/Off.
- Connection reads Online or Offline; VPN use is not detected. Every row is filled from live state when the pane opens. Last check shows the result and time of the most recent check in plain words, such as "Passed, 2 minutes ago"; it is saved across launches, and the check onboarding runs counts. Before any check has run it reads "Not checked yet". **Run check** refreshes every row, and it stays the user's choice, because it reads a public test video over the network.
- **Copy report** confirms the copy and puts a redacted plain-text block on the clipboard (redaction per spec §8.5).
- **Share diagnostic bundle** first asks _Share these files?_, listing each file's name and size (§4.9), then hands the `DiagnosticBundle` zip (app-log tail, the most-recent job's log and this report) to the system share sheet (`NSSharingServicePicker`): Mail, AirDrop, Save to Files, and so on. These are the only places either action lives, not Preferences → Updates or About.

---

### 4.8 About

A top-level nav destination (§4.1), still named **About**. A two-tab page, **The Product** (the About page below) and **The Person** (the Developer page below), selected via the app chrome's shared left rail (§4.1) over a scrolling pane — same shell as Preferences (§4.6). The health strip stays global chrome — present here exactly as on Home and Preferences. **About MediaGrabber** in the menu bar opens this page. How to use the app is explained in Help (§4.12).

**About** is a short in-app product page in the same shape as The Person: one centred column that fits the default window without scrolling, in this order:

1. **Identity** — the orb, the app's name, a one-line promise and the version, with a **Check for updates** text link beside it that turns into a short status while it works. The check opens the app update window, which shows the result.
2. **About MediaGrabber** — a heading and two short paragraphs, the same text in both themes: what the app is, with scenes of why to keep things and the licence; then the privacy paragraph (data stays on the Mac; no account, analytics or telemetry; logs stay unless shared; list and history in the app's own folders). A right-aligned line, **Developed with care by Shardul Lingwal**, follows; the name opens The Person. The tools it is built on are credited under Licenses, not here.
3. **Links** — one row with no heading of five standard-height (34pt) buttons, the same tinted buttons and icons as the Developer links (§3.5): **What's new** (the online release notes), **Licenses**, **Privacy**, **Project page** and **Report a problem**, which opens Diagnostics with its button to the online report form (§4.7).

**Privacy statement** — **Privacy** opens the statement in a dialog (§4.9): a lock icon and the title _Privacy_, the one-line promise, then plain text under headings (what goes over the internet, your sign-in, your clipboard, what is saved on your Mac, sharing a report) in a scrolling body, and a **Close** button. It names no third-party tool or service, and states that a chosen browser's sign-in is passed to the site being downloaded from.

There are no Included tools or Diagnostics rows. The app's version and its update are in Preferences → Updates; Diagnostics (§4.7) shows the downloader and media tools as a state, not a version.

**The Person** (the Developer page) is the developer's showcase: a visitor should leave knowing that this person builds good things. It is one centred column, in this order, and fits the default window without scrolling:

1. **Identity** — the developer's photo (included in the app) in a circle, circled by the oracle orb's rings and lights (§4.2.5) as the page's signature feature: the far half passes behind the photo, the near half in front, and they lean towards the pointer. Then the name and a headline that differs by theme. Aurora: “Distributed systems by profession. Useful tools by choice.” Tape Deck: “Backend by trade, tinkerer by habit.” The headline and **About me** are the only text in the app that differs by theme. The rings are still under Reduce Motion. The near half may cross the lower part of the photo.
2. **About me** — two paragraphs of up to about 60 words, neither mentioning availability. The first introduces the developer through work and education; the second covers MediaGrabber, other projects and interests. Aurora is professional, Tape Deck friendly and playful. The final text is in the mockup.
3. **Links** — one row with no heading of four standard-height (34pt) buttons (§3.5), each only as wide as its icon and name, tinted with a faint wash and coloured icons (Aurora: `--accent`, with a border of the same tone; Tape Deck: `--accent-2`, with its usual ink border): GitHub (`https://github.com/Mshardul`), LinkedIn (`https://linkedin.com/in/mshardul`), Portfolio (`https://mshardul.github.io`) and Email (`shardullingwal94@gmail.com`).

There is no work-with-me block, and no **Source code** or **License** rows. All content is bundled with the app and changes with a release. **Report a problem** is on About. Support or donation links come later, once the accounts exist.

Both pages are drawn in `docs/mockups/screens/about.html`; The Product's text is final.

---

### 4.9 Dialogs

#### One card

Confirmation, notice, passcode and health chip dialogs (§4.1) share one card: same width, header, spacing and button placement. A field, progress, an issue list or a **Details** disclosure sits in the body with the message.

- **Scrim** — the whole window dims behind a `--ground` fill at ~60% alpha; clicks on the scrim do nothing (the choice is explicit).
- **Card** — centred, `--panel-solid` fill, theme border, `cardRadius` and elevation shadow. Width follows the window layout: 420pt at Compact, 460pt at Regular, 520pt at Wide; text and buttons keep their size (§3.7). Three bands split by hairline dividers: header, body and button row, each padded `s5` at the sides. A health chip dialog has no button row; its actions sit under each issue.
- **Header** — type icon at 19×19 beside the title, never above it, at least as tall as a compact button; only the health chip dialog has a close button. A health chip dialog shows the mark of its most severe level there instead (§4.1), the Healthy check when nothing is wrong. Title is `displayFont` 15 semibold, `--headline`.
- **Message** — `bodyFont` 13, `--dim`, one line. Wording is written to fit; the ellipsis is a safety limit. A link as the message is shortened in the middle.
- Optional **Don't ask again** checkbox (not a switch).
- **Buttons** — right-aligned, `s2` gap, sentence case, sized by §3.5. Cancel is plain `--panel` and is left out of a notice. The confirm button is filled: `--danger` when destructive, else `--accent` (the `--go` gradient on Aurora), with an `--onAccent` label.
- **Motion** — the card scales and fades in over `--dur` / `--ease`; it appears at once under Reduce Motion.
- **Keyboard** — Return presses the filled button, destructive ones included; Esc cancels or closes a notice.
- **VoiceOver** — a modal alert (`.isModal`) with focus kept inside; the icon type, title and message are read when it appears.

#### Icon types

| Type    | Icon                      | Used for              |
| ------- | ------------------------- | --------------------- |
| Error   | circled `x`, `--danger`   | Destructive actions   |
| Warning | triangle alert, `--warn`  | Something that failed |
| Info    | circled `i`, `--accent-2` | Everything else       |

#### Wording

In a question, the title asks and the message gives only the consequence. A message never repeats the question.

| Dialog | Type | Title | Message | Buttons (filled last) |
| --- | --- | --- | --- | --- |
| Passcode | info | Enter passcode | Enter the passcode the owner gave you. | Cancel · Continue |
| Name already here | info | A file with this name is already here | Replace moves “_file name_” to the Trash. | Skip (text only, left) · Replace · **Keep both** |
| Delete a waiting download | error | Delete this download? | You'll lose this new video. It still needs a name. | Delete · **Keep** |
| Download again | info | Download again? | You've already downloaded this. | Cancel · Download again |
| Already listed | info | Already in your list | This link hasn't finished downloading. | Download again · **Cancel** |
| Try again | info | Try this one again? | It's in your list but didn't finish. | Cancel · Restart |
| Force start | info | Start this now? | The oldest active download goes back to the queue. | Cancel · Start now |
| Sign-in site | info | Use sign-in for this site? | MediaGrabber will use your browser sign-in for _site_. | Not now · Use sign-in |
| Clear sorting | info | Clear sorting? | Moving rows turns off sorting. | Cancel · Move rows |
| Move the app | info | Move MediaGrabber to Applications? | Move it to get the updates that keep downloads working. | Not now · Move |
| Remove | error | Remove this download? / Remove _N_ downloads? | You keep the files you already have. | Cancel · Remove |
| Cancel playlist | error | Cancel this playlist? | Downloads stop. You keep the files you already have. | Keep downloading · Cancel downloads |
| Cancel selected | error | Cancel selected downloads? | Downloads stop. You keep the files you already have. | Keep downloading · Cancel downloads |
| Share diagnostics | info | Share these files? | Zipped into one file. (then each name and size) | Cancel · Share |
| License missing | warning | Couldn't open the license | Its text is missing from this copy of MediaGrabber. | OK |
| Reset settings | error | Reset settings? | Preferences reset. Downloads and columns stay. | Cancel · Reset |
| Quit | error | Quit MediaGrabber? | Unfinished downloads stay in your list for next time. | Cancel · Quit anyway |
| Save failed before quit | warning | Couldn't save before quitting | Quitting now loses your latest changes. | Cancel · Quit anyway |
| Uninstall | error | Uninstall MediaGrabber? | The app and its list go. You keep your files. With unfinished downloads: _N downloads stop. You keep your files._ (_1 download stops._) | Cancel · Uninstall |
| File moved | warning | File moved | The file is no longer at that location. | OK |
| Log unavailable | warning | Log unavailable | This download's log is no longer available. | OK |
| Bad incoming link | warning | Couldn't open that link | The link was missing or not a web address. | OK |
| Already in Applications | warning | Already in Applications | Quit this copy and open the one in Applications. | OK |
| Move failed | warning | Couldn't move MediaGrabber | Drag it into your Applications folder. | OK |
| Uninstall failed | warning | Couldn't remove MediaGrabber | Its data couldn't be deleted, so it's still installed. | OK |
| Share failed | warning | Couldn't share the diagnostics | The file to share couldn't be created. Use Copy report instead. | OK |
| Uninstall incomplete | warning | One step left | App data is gone. Move the app to the Trash. | OK |

The uninstall message drops its last sentence when nothing is unfinished. The save-failed quit dialog keeps each failure's own sentence in its Details disclosure. Every row above is drawn in `docs/mockups/screens/dialog.html` and its sibling pages, except the passcode (Home → Problems).

- **Name already here** appears while the download runs, one at a time. Esc leaves the question for later: the row then offers **Choose file name**. On a drive without a Trash the message reads _"Replace deletes “file name”."_ A file name too long for the line is shortened in the middle, keeping its start and extension. The dialog is withdrawn when its job is cancelled, removed or fails.
- **What stays and what goes** is told from the user's side: lead with what they lose, mention what they keep only to calm a real fear, name no folders, app states or internals (no "saved", "unsaved", "partial files", "logs" or "app data"), and when something complete would be lost, say how many. "Video" reads "file" for audio.
- **A download waiting for its name** is complete, so Cancel does not apply to it: its row offers no Cancel and batch cancels leave it alone. Removing one asks **Delete a waiting download**. Removing several, or uninstalling, while one waits shows _"You'll lose 1 new video that still needs a name."_ as the message (_"You'll lose 2 new videos that still need names."_), in place of any other uninstall or remove line. **Don't ask again** never hides these warnings.
- **Already listed** (the match is active, waiting or paused) inverts the fill: **Cancel** is filled and rightmost, so Return does not download twice.
- **Try again** replaces it when the match is failed or cancelled; **Restart** restarts that row, adding no second one.
- **Don't ask again** appears on removing a single row and on both cancel dialogs. Removing several rows always asks. **Reset settings** brings every suppressed question back.

#### Windows the app does not draw

The macOS file and folder pickers keep the system design. A missing downloader has no dialog of its own: onboarding (§4.5) and the Tools chip (§4.1) report it. App updates use the dialog card (§4.9) over the dimmed main window, not the update library's standard window. Its states are checking, up to date, update found (`Skip` · `Later` · `Update`, with a **What's new** link), found while downloads are running (the message is the quit line, unfinished downloads stay in the list), downloading (a progress bar and **Cancel**), installing (no buttons) and failed (**Close** · **Try again**). The leading icon is the table's status icon for the moment, per theme: probing, completed, restart, running, cooldown, failed (§4.2.3). Drawn in `docs/mockups/screens/chrome-update.html`.

---

### 4.10 SkinnedSegment

A skinned segmented control, `import SwiftUI` only, generic over the option type.

```swift
struct SkinnedSegment<Option: Hashable>: View {
    init(_ options: [Option], selection: Binding<Option>, label: @escaping (Option) -> String)
}
```

- 2–3 options, all rendered as segments in a `--panel` track with a `--stroke` border; the selected segment gets a `--panel-solid` fill. Radius is the theme's `chipRadius`.
- **Equal-width segments** within one control, which fills its Preferences row's control column (§4.6).
- One tap selects. No popover. Left / Right arrow moves selection when focused; VoiceOver exposes it as a segmented control with the option labels, the selected segment carrying `.isSelected`.

**Used by:** Theme (Appearance), Media type, Audio format and the other On/Off and Last used choices (Downloads), Use sign-in for (Sign-in & cookies).

### 4.11 SkinnedPicker

A skinned dropdown. **It is a popover, not a modal** — picking one value from a short list is a lightweight, anchored interaction.

```swift
struct SkinnedPickerRow<Option: Hashable>: Identifiable {
    var id: Option
    var title: String
    var subtitle: String?   // nil -> single-line row
}

struct SkinnedPicker<Option: Hashable>: View {
    init(caption: String,
         rows: [SkinnedPickerRow<Option>],
         selection: Binding<Option>,
         triggerLabel: String? = nil)   // defaults to the selected row's title
}
```

- **Trigger** — a button showing the current selection's label + a chevron, `--panel` fill, `--stroke` border, theme `controlRadius`. The fixed button width of §3.5, never the label's.
- **Popover** — opens below the trigger (flips above if no room). `--panel-solid` fill, theme border + `cardRadius` + elevation matching the confirmation-dialog card (glow on Aurora, hard offset shadow on Tape Deck).
  - **Width** — sized to the picker's widest row (caption / label / subtitle), clamped `[trigger width … 340pt]`. No single global width.
  - **Caption header** — a `--faint` uppercase label naming what is being chosen, with a hairline `--hair` rule under it.
  - **Rows** — label; optional second-line **subtitle** in `--dim` (`nil` → single-line row); a checkmark (`--accent`) on the selected row; hover / arrow-key highlight uses a translucent accent wash. **No row icons.**
- Keyboard: Return / Space opens; Up / Down move the highlight; Return selects; Esc closes without changing. VoiceOver: a pop-up button; the selected row is announced.

**Used by:** the Home choices row (Type, Format, Language, Save to) and Preferences (Video quality, Filename format, Browser, Firefox profile, Video player, Audio player).

### 4.12 Help

A top-level destination (§4.1) where the oracle orb answers questions about using the app. The Mac's **Help** menu opens it. The top-bar order is Home, Preferences, Help, About. It has the same shell and page title as Preferences (§4.6), with three pages in the left rail:

| Page | Questions |
| --- | --- |
| **Ask** | Which sites work, where the file is, which quality, only the sound, a whole playlist, whether it is allowed |
| **Add links** | Paste, Drag, Copy, Share |
| **Fix a problem** | Won't start, stopped halfway, very slow, wants a sign-in, private or unavailable, something else |

- **Nothing picked:** the orb sits in the middle, with the questions underneath. The questions are standard buttons (§3.5) in three columns, or two when a page has four.
- **Picked:** the orb moves to the left without changing size, and the answer comes out of it on the right. The chosen question takes the filled button style. Choosing it again returns the orb to the middle.
- **Answer:** always five parts: headline, three numbered steps, a note and one filled button. The headline and steps are separate bubbles of one width; they leave the orb one after another. With Reduce Motion on, nothing travels.
- **Words:** fixed text that never reacts to the app's state. A new need gets a new question. Download statuses have no page of their own.

Layout and wording are approved and drawn in `docs/mockups/screens/help.html`.

---

## 5. Palette token sets

Every palette defines the full set. Names are stable across palettes; only values change. `--on-accent` is the text colour that sits on a solid `--accent` or `--go` fill.

### 5.1 Token list

```
--ground        app window backdrop (behind the card)
--panel-solid   main body / card fill
--panel         raised small surfaces (chips, selects, inputs) — may be translucent
--panel-hi      slightly stronger raised surface
--stroke        structural border
--hair          table row rule / faint divider
--text          primary text
--dim           secondary text
--faint         tertiary / placeholder — reaches 4.5:1 contrast on every surface
--headline      headline text (often = --text or a touch brighter)
--on-accent     text on a solid accent or --go fill
--accent        primary accent / "downloading" / kicker
--accent-ink    the accent for text, thin lines and icons (Aurora: = --accent; Tape Deck: a darker accent), at least 4.5:1 on every surface
--accent-2      secondary accent / "queued" / links / playlist group / selected-row wash at 10%
--warn          cooldown / attention
--healthy       level marks, one value per theme (Aurora `#5EE08A`, Tape Deck `#2E7D32`)
--warning       as above (Aurora `#FFD84B`, Tape Deck `#F2C200`)
--problem       as above (Aurora `#FF9142`, Tape Deck `#E8710A`)
--blocked       as above (Aurora `#FF6B6B`, Tape Deck `#B3261E`)
--danger        failure / error (fills)
--danger-fill   fill of a destructive button (Aurora: = --danger; Tape Deck: = --danger-ink)
--on-danger     label on that fill (Aurora: = --on-accent; Tape Deck: white)
--danger-ink    failure text and icons (Aurora: = --danger; Tape Deck: darker), at least 4.5:1 on every surface
--go            Go button fill (Tape Deck: solid, the palette accent; Aurora: use --go-fill)
--ring-a        logo ring start (Aurora: --accent; Tape Deck: the palette's amber)
--go-fill       Go button gradient (Aurora)
--bar-fill      progress bar fill
--glow-a        glow inner colour (Aurora elevation)
--glow-b        glow outer colour (Aurora elevation)
```

### 5.2 Tape Deck palettes (light)

Shared: `--ground` is a warm off-white a shade darker than `--surface` (`--panel-solid`). `--on-accent` = `--ink`. Elevation = hard shadow, no glow tokens used.

`--warn` is a dark amber (`#915402` / `#885914` / `#7F5B1A`) chosen to hit WCAG AA for normal text on every surface of each palette — it is used as text and as the glyph tint (cooldown copy). `--go` is the filled button, and in Tape Deck it follows each palette's accent (Rust is lightened so `--on-accent` text reads at 4.5:1 or better); `--ring-a` keeps the old per-palette amber for the logo ring. Aurora `--warn` is unchanged.

**Tape Deck / Teal & Rust** _(default for this theme)_

| token | value |
| --- | --- |
| --ground | `#F3E9D8` |
| --panel-solid (surface) | `#FBF4E6` |
| --panel | `#F3E9D8` |
| --stroke / --ink | `#2B2118` |
| --hair | `rgba(43,33,24,.18)` |
| --text | `#2B2118` |
| --dim / --faint | `#6E604B` |
| --brand (header) | `#0E5C57` |
| --accent | `#D2601A` |
| --accent-2 | `#0E5C57` |
| --warn | `#915402` |
| --danger | `#B4472A` |
| --accent-ink / --danger-ink | `#9D4C19` / `#A64328` |
| --go | `#DE7126` |
| --ring-a | `#E4A11B` |
| --bar-fill | `#9D4C19` |
| status: downloading / saved / fail / cooldown / queued | `#CFE3E1` / `#D9E8C8` / `#F3D2C3` / `#F6E2B8` / `#FBF4E6` |

**Tape Deck / Plum & Blush**

| token | value |
| --- | --- |
| --ground | `#EFE9E9` |
| --panel-solid (surface) | `#FBF5F5` |
| --panel | `#EFE9E9` |
| --stroke / --ink | `#281E26` |
| --hair | `rgba(40,30,38,.18)` |
| --text | `#281E26` |
| --dim / --faint | `#6A6068` |
| --brand (header) | `#5A2E52` |
| --accent | `#E98C89` |
| --accent-2 | `#5A2E52` |
| --warn | `#885914` |
| --danger | `#C25B57` |
| --accent-ink / --danger-ink | `#875457` / `#9A4B4A` |
| --go | `#E98C89` |
| --ring-a | `#E8B24A` |
| --bar-fill | `#875457` |
| status: downloading / saved / fail / cooldown / queued | `#E1DCEC` / `#D8E6D0` / `#F4D6D6` / `#F3E3C0` / `#FBF5F5` |

_Note: with Blush as `--accent`, warning/cooldown reads softer. Confirmed acceptable in review._

**Tape Deck / Navy & Aqua**

| token | value |
| --- | --- |
| --ground | `#E7E9E7` |
| --panel-solid (surface) | `#F5F6F3` |
| --panel | `#E7E9E7` |
| --stroke / --ink | `#1B222A` |
| --hair | `rgba(27,34,42,.18)` |
| --text | `#1B222A` |
| --dim / --faint | `#5B6269` |
| --brand (header) | `#1F3350` |
| --accent | `#2FA69A` |
| --accent-2 | `#1F3350` |
| --warn | `#7F5B1A` |
| --danger | `#D9694C` |
| --accent-ink / --danger-ink | `#266C69` / `#934F3F` |
| --go | `#2FA69A` |
| --ring-a | `#F2B12E` |
| --bar-fill | `#266C69` |
| status: downloading / saved / fail / cooldown / queued | `#D6E6E3` / `#D8E6D0` / `#F3D8CC` / `#F6E6B6` / `#F5F6F3` |

### 5.3 Aurora palettes (dark)

Shared: `--panel` = `rgba(255,255,255,.05)`, `--panel-hi` = `rgba(255,255,255,.08)`, `--hair` = `rgba(255,255,255,.06)`, `--on-accent` = `#07080B`. Elevation = glow.

**Aurora / Mint & Iris** _(app default)_

| token               | value                                            |
| ------------------- | ------------------------------------------------ |
| --ground            | `#0C1013`                                        |
| --panel-solid       | `#0E1117`                                        |
| --stroke            | `rgba(255,255,255,.12)`                          |
| --text              | `#EDF0F5`                                        |
| --dim               | `#9AA3B2`                                        |
| --faint             | `#858D97`                                        |
| --headline          | `#F4F6FA`                                        |
| --accent            | `#5EF2C8`                                        |
| --accent-2          | `#8B7BFF`                                        |
| --warn              | `#FFC24B`                                        |
| --danger            | `#FF7A6B`                                        |
| --go-fill           | `linear-gradient(135deg,#5EF2C8,#8B7BFF)`        |
| --bar-fill          | `linear-gradient(90deg,#5EF2C8,#8B7BFF)`         |
| --glow-a / --glow-b | `rgba(94,242,200,.14)` / `rgba(139,123,255,.16)` |

**Aurora / Lime & Forest**

| token               | value                                           |
| ------------------- | ----------------------------------------------- |
| --ground            | `#0A0F0C`                                       |
| --panel-solid       | `#0C1210`                                       |
| --stroke            | `rgba(190,255,210,.13)`                         |
| --text              | `#E9F2EC`                                       |
| --dim               | `#93A99C`                                       |
| --faint             | `#809188`                                       |
| --headline          | `#F2F8F3`                                       |
| --accent            | `#B6F04A`                                       |
| --accent-2          | `#4ED6A0`                                       |
| --warn              | `#F2C14E`                                       |
| --danger            | `#FF6F6F`                                       |
| --go-fill           | `linear-gradient(135deg,#B6F04A,#4ED6A0)`       |
| --bar-fill          | `linear-gradient(90deg,#B6F04A,#4ED6A0)`        |
| --glow-a / --glow-b | `rgba(182,240,74,.16)` / `rgba(78,214,160,.14)` |

**Aurora / Magenta & Violet**

| token               | value                                            |
| ------------------- | ------------------------------------------------ |
| --ground            | `#100C14`                                        |
| --panel-solid       | `#120E16`                                        |
| --stroke            | `rgba(230,190,255,.14)`                          |
| --text              | `#F1EAF5`                                        |
| --dim               | `#A996B5`                                        |
| --faint             | `#94879E`                                        |
| --headline          | `#F7F2FA`                                        |
| --accent            | `#F25C9E`                                        |
| --accent-2          | `#9B6BFF`                                        |
| --warn              | `#FFC24B`                                        |
| --danger            | `#FF6B6B`                                        |
| --go-fill           | `linear-gradient(135deg,#F25C9E,#9B6BFF)`        |
| --bar-fill          | `linear-gradient(90deg,#F25C9E,#9B6BFF)`         |
| --glow-a / --glow-b | `rgba(242,92,158,.16)` / `rgba(155,107,255,.16)` |

---

## 6. Implementation notes

- SwiftUI: express palettes as a `Palette` struct of `Color`s selected by `@AppStorage` theme + palette keys; themes differ in more than colour (fonts, corner radii, elevation modifier) so model a `Theme` protocol/enum with those as properties, not just a colour set.
- The logo (the orb) is one small reusable view driven by an `isActive` flag; honour `accessibilityReduceMotion`.
- Quality floor: full keyboard navigation, visible focus rings, VoiceOver labels on every icon button, `prefers-reduced-motion` respected, window usable down to a narrow width (table scrolls horizontally inside its own container; the page never scrolls sideways).
- Column state (order, visibility, widths, sort) persists as `ColumnConfig` in `columns.json` via `Persistence` (the same mechanism as queue/history), keyed independently of both `Preferences` and window state.
