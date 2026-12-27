# Product page design

## Intent

The page is mainly for ordinary Mac users: they see what MediaGrabber does, download it and get past the first-launch warning. Developers and recruiters get a clear path to the source code that does not compete with the download.

## Goals

- One click on a Mac downloads the newest disk image.
- A first-time user can follow the install and first-launch steps by matching pictures to their screen.
- Everything the page says about the app and about privacy is true.
- The page keeps the draft's look, section order and both themes (Aurora, Tape Deck).
- The page stays easy to change as the app grows.

## Non-goals

- A new visual direction or layout.
- A build step, framework or package for the site.
- A logo redesign.
- A theme palette picker.
- The README rewrite.

The page has failed if a visitor cannot download from it, if a panel shows a control the app does not have, or if the animation leaves a blank window.

## Approaches

### Layout

| Option | Trade-off |
| --- | --- |
| Keep the draft | Keeps a finished look; the work goes into what is broken. |
| Big screenshot first, one per feature | Grows easily; loses the draft's motion and character. |
| Install steps first, short page | Fewest people lost at the warning; little room to show the app. |
| One window the visitor clicks through | Compact; most pictures stay hidden. |

**Chosen:** keep the draft. It is stronger than the alternatives.

### Files

| Option | Trade-off |
| --- | --- |
| One `index.html` | Least change; gets long and hard to work in. |
| Plain HTML, CSS and script files | Parts change on their own; no tooling. |
| Templates, as in the mockups | Less repetition; adds a build step for one page. |

**Chosen:** plain files.

## Structure

```
site/
  index.html
  css/tokens.css          colours, type, radii and shadows for both themes
  css/base.css            reset, fonts, page layout
  css/components/         button, switch, panel, row, pill, step, disclosure
  css/sections/           header, hero, banner, how, features, privacy, install, faq, footer
  js/main.js              starts the behaviours
  js/theme.js             theme switch
  js/hero-story.js        hero animation and Replay
  js/motion.js            plays animations when in view, then rests them
  js/share.js             phone button
  assets/fonts, icons, install, share-card.png
```

- A component is one CSS file with its class, plus a script module only when it has behaviour. A section file holds only how that section arranges components.
- All text and structure are in `index.html`, so the page reads fully with scripts off.
- Colours and sizes come from `tokens.css`; nothing else hard-codes them.
- Scripts are ES modules. No inline styles or scripts.
- Semantic HTML, keyboard use, visible focus, WCAG AA contrast and the reduced-motion setting are kept or added.

## Page content

The banner keeps to the content width, and a thin line separates neighbouring sections. The section order is the draft's: header, hero, word banner, three steps, four features, privacy, install, FAQ, footer. The mockup notice and the "placeholder window" label are removed.

### Links

- **Download for Mac** (header, hero, Install heading and footer): `https://github.com/Mshardul/MediaGrabber/releases/latest/download/MediaGrabber.dmg`.
- A line under the hero button links to the first-launch steps.
- **Header**: a rounded bar with the brand, links to the home sections and the other pages, the theme switch and Download. On a narrow window the section links go; on a phone Download goes too. It stays at the top while the page scrolls.
- **Footer**: full width below a dashed line: the brand, the tagline, links to the sections, the privacy notes and the source code, Download with the system requirement, and the licence line. Every link that leaves the site opens in a new tab, and every such text link is marked with an arrow.
- **Privacy**: "See the full privacy notes" links to `PRIVACY.md` in the repository.

### Phone visitors

On a narrow screen the download button is replaced by **Send to my Mac**, which opens the share sheet with the page address. Without a share sheet it copies the address and says so. If copying fails, it shows the address as text.

### App panels

The panels are drawn, modelled on the real screens. Cropping and animation are allowed; showing a control or state the app does not have is not.

| Panel | Modelled on |
| --- | --- |
| Hero | Home with a checked link: title, "Saves as" name, the Video, quality, language and folder menus, Grab, then progress and Saved |
| Several at once | The download list |
| Playlists | The playlist picker and the grouped rows |
| Just the audio | The Type menu and the audio format |
| Sign-in | The app's age-restricted sentence, word for word |

### Privacy text

> **No account. No tracking.** Your list, history and logs stay on your Mac. MediaGrabber goes online to:
>
> - get what you ask for, from the site it's on
> - check that downloading works, using a public test video
> - ask GitHub for app updates (you can turn this off) and for a small list that keeps YouTube downloads working (always on)
>
> While the app is in front, it looks up links you copy. You can turn that off.

### Install pictures

Seven real captures: the disk image window, dragging to Applications, first launch, the "Not Opened" message, Privacy & Security with Open Anyway, the final confirm, and the Touch ID or password prompt. The maintainer takes them from a disk image that macOS treats as downloaded. They are the only pictures that are not drawn, because a visitor stuck at a warning has to match their screen exactly. The page is not published until all seven are in.

## Motion

- The hero window loads already showing the link and title, plays through to Saved once, stays there and offers **Replay**.
- The word banner keeps moving while it is in view.
- Stickers, spinning marks, halo and feature panels play for a few seconds when they come into view, then rest.
- The pointer-following tilt and glow stay.
- With reduced motion on, everything shows its final state and there is no Replay.

## Sharing the link

- The page has a description, and Open Graph and Twitter card tags: title "MediaGrabber: free Mac app", text "Save video or audio from a link. No account."
- The card picture is 1200×630 in Aurora: the logo and name, "Paste a link. Grab the media.", "Free for Mac", and a small app window drawn large enough to read in a chat thumbnail.
- It is a committed PNG, redone when the look, the tagline or the logo changes.

## Release and publishing

- A release carries `MediaGrabber.dmg`, a copy of the versioned disk image, listed in `SHA256SUMS`. The update feed keeps using the versioned name.
- A push to `site/` no longer publishes. The release workflow starts `pages.yml` on `main` after the release is published, and not on a dry run. `make site-deploy` publishes a later page fix by hand.
- The page first goes public with 0.1.0.

## Checks

- The project's Prettier formatting, used for Markdown today, also covers the site's HTML, CSS and script files. No linter is added.
- A script test fails when a link on the page is empty or `#`, when a file the page refers to is missing, or when the download link and the release asset list disagree on the file name.
- The existing release tests cover the added asset.
- The release checklist gains: compare each panel and privacy sentence with the app. Its first-launch step says Privacy & Security, Open Anyway, matching the README and the page.

## Tickets

- mg-222 covers this design. Its description changes from "real screenshots" to drawn panels and real install captures.
- mg-248 narrows to the README's screenshots.

## Left to the builder

Exact class names, the split of rules between component files, the timing of each animation and the layout of the share card.
