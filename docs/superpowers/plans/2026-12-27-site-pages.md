# Site Pages Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Turn the one-page product site into Home, Help, Privacy, About the developer and Not found, sharing one header, footer and set of components.

**Architecture:** Jinja2 templates in `site-src/` are built by `scripts/site-build.py` into `build/site/`, which is what the checker, the tests and GitHub Pages use. Built files are never committed.

**Tech Stack:** Python 3.15, Jinja2, markdown-it-py, plain HTML/CSS/ES modules, bash script tests.

**Spec:** `docs/superpowers/specs/2026-12-27-site-pages-design.md`, on top of `docs/superpowers/specs/2026-12-27-product-page-design.md`.

**Mockups:** `build/site-mockups/` (not committed). Serve with `.venv/bin/python -m http.server -d build/site-mockups`. Chosen: `help-c.html` (Help), `privacy-b.html` (Privacy), `404-l.html` (Not found), `menu-1.html` (phone menu), `dev-w3.html` (developer layout; its words are old, the spec's words win).

## Global Constraints

- No git commands. No `xcodebuild`; use `make`. Use `.venv/bin/python`, never system `python3` (CI is the exception).
- Comments are one line, only why. No phase, ticket or spec-section references in code or page copy.
- Every error is handled or logged; no silent catch.
- Pins live once, in root `requirements.txt`: `jinja2==3.1.6`, `markupsafe==3.0.4`, `markdown-it-py==4.4.0`, `mdurl==0.1.2`.
- Addresses: `/`, `/help/`, `/privacy/`, `/about/`, `404.html`, published under `https://mshardul.github.io/MediaGrabber/`.
- Pages read fully with scripts off; the menu opens without scripts. Only the email address and the theme switch need scripts.
- Every page's content spans the header's width.
- Both themes, Aurora and Tape Deck. Animations stop under reduced motion.
- New lint or format settings and suppressions need the maintainer's approval.
- Markdown is one paragraph per line.

## Review Focus

- Phone menu left open after tapping a link to a section of the same page: it closes, and the section is visible (Task 4).
- A link straight to one Help entry, such as `help/#private`: that entry is open and clear of the header (Task 6).
- A wrong address several folders deep: the 404 page still has its styles and its links work (Task 8).
- Storage blocked or a saved theme: no flash of the other theme, no script error (Task 4).
- A failed row showing a message Help does not list (the downloader's own text): Help still tells the user what to do next (Task 6).

## File structure

```
site-src/
  layout.html                 head, sprite, header, footer, scripts
  parts/                      header.html, footer.html, ui.html (shared macros)
  pages/                      index.html, help.html, privacy.html, about.html, 404.html
  data/help.json              Help groups and entries
  static/{css,js,assets}      moved from site/
scripts/site-build.py         builds build/site/
scripts/tests/test_site_build.sh, test_site_help.sh
```

---

### Task 1: Ticket rows

**Files:** Modify `tickets.md`, `ticket-setup.md`, `roadmap.md`.

- [x] **Step 1:** Re-read the highest id in `tickets.md` (mg-329 when this plan was written). Add four rows, type `improvement`, component `tooling`, epic `product-page`, Release `0.1.0`, status `todo`, priority `p2`: site build with shared header, footer and checks (5 points); About the developer page (3); Help page (5); Privacy page (2). The Not found page is part of the site build row. Help, Privacy and About depend on the site build row.
- [x] **Step 2:** Point the `product-page` epic in `ticket-setup.md` and its line in `roadmap.md` at both specs.
- [x] **Step 3:** Run `grep -c "^| mg-330 " tickets.md` for each new id. Expected: `1`.

### Task 2: Checker handles a site of several pages

**Files:** Modify `scripts/site-check.py`, `scripts/tests/test_site.sh`.

**Interfaces:** Produces `site-check.py [--publishing] <dir>` that validates every page under `<dir>`; root-relative links are valid only when they start with `/MediaGrabber/` and resolve inside `<dir>`.

- [x] **Step 1:** Add failing cases to `test_site.sh`, with a second page `help/index.html` in `clean_site`:

| Link added | Result |
| --- | --- |
| `<a href="help/">` | passes |
| `<a href="help/#gone">` | rejected, message holds `help/#gone` |
| `<a href="gone/">` | rejected, message holds `gone/` |
| a folder without `index.html` | rejected |
| `<a href="/MediaGrabber/help/">` | passes |
| `<a href="/help/">` | rejected (existing case `/assets/shot.png` stays rejected) |

- [x] **Step 2:** Run `bash scripts/tests/test_site.sh`. Expected: the new cases FAIL.
- [x] **Step 3:** Collect ids per page first, then check links: a link to a folder means its `index.html`; a fragment is checked against the target page's ids.
- [x] **Step 4:** Run it again. Expected: `all tests passed`.

### Task 3: Build the home page from templates

**Files:** Create `scripts/site-build.py`, `scripts/tests/test_site_build.sh`, `site-src/layout.html`, `site-src/parts/*`, `site-src/pages/index.html`. Move (with `mv`) `site/css`, `site/js`, `site/assets` to `site-src/static/`; delete `site/index.html` once the built page matches it. Modify `requirements.txt`, `docs/mockups/requirements.txt` (delete it and any mention of it), `Makefile`, `.github/workflows/pages.yml`, `.github/workflows/docs-format.yml`, `.pre-commit-config.yaml`, `.prettierrc.json`, `scripts/tests/test_site.sh`, `scripts/tests/test_pages_publish.sh`, `scripts/site/share-card.html`, `docs/development.md`, `docs/release-checklist.md`.

**Interfaces:**

- Produces `python scripts/site-build.py [out]` (default `build/site`): empties `out`, renders every file in `site-src/pages/` and copies `site-src/static/` into `out`. `index.html` → `out/index.html`; `404.html` → `out/404.html`; `name.html` → `out/name/index.html`.
- Template variables: `root` (`""` for home, `"../"` for folder pages, `"/MediaGrabber/"` for 404), `page` (`"home"`, `"help"`, `"privacy"`, `"about"`, `"404"`), `address` (the page's full published URL).
- Jinja runs with `StrictUndefined` and autoescape on; a template error stops the build with a non-zero exit.

- [x] **Step 1:** Save a copy of today's `site/index.html` to the scratchpad. Write `test_site_build.sh`: builds into a temporary folder; `index.html`, `css/base.css`, `js/main.js`, `assets/share-card.png` exist; `site-check.py` passes on the folder; a stale file placed in the folder before the build is gone after it.
- [x] **Step 2:** Run it. Expected: FAIL, no `scripts/site-build.py`.
- [x] **Step 3:** Add the pins, run `make venv`, write the builder and split the page into layout, header, footer and home.
- [x] **Step 4:** Run the test. Expected: PASS. Compare the built `index.html` with the saved copy, ignoring whitespace. Expected: no difference in content.
- [x] **Step 5:** `make site` builds and serves `build/site` on `127.0.0.1`. `pages.yml` sets up Python from `.python-version`, installs `requirements.txt`, builds, runs `site-check.py --publishing build/site` and uploads `build/site`. In `test_pages_publish.sh`, `checked_before_upload` also requires the build line before the check, and the upload path `build/site`. The "committed page passes" case in `test_site.sh` builds first.
- [x] **Step 6 (approved):** Point the `prettier-site` hook at `^site-src/.*\.(css|js)$`, the `.prettierrc.json` override at `site-src/**` and `docs-format.yml` at `site-src/**`.
- [x] **Step 7:** Run `bash scripts/run-script-tests.sh` and `make fix`. Expected: all pass.

### Task 4: Shared header, footer, phone menu and theme

**Files:** Modify `site-src/layout.html`, `site-src/parts/header.html`, `footer.html`, `static/js/main.js`, `static/css/components/disclosure.css`, `sections/header.css`; create `static/css/components/burger.css`, `static/js/menu.js`; modify `scripts/tests/test_site_build.sh`.

**Interfaces:** Produces the layout every later page extends: `{% extends "layout.html" %}` with blocks `title`, `description`, `head`, `content`. Header and footer need only `root` and `page`.

- [x] **Step 1:** Add failing checks: each built page's `<header>` and `<footer>` are identical once `root` and `aria-current` are removed; header nav is Features, Install, FAQ, Help; footer is Features, Install, FAQ, Help, Privacy, About the developer, Source code; the current page's link has `aria-current="page"`.
- [x] **Step 2:** Run. Expected: FAIL.
- [x] **Step 3:** Build the header and footer. Features, Install and FAQ are `#id` on home and `{{root}}#id` elsewhere (`./` when `root` is empty).
- [x] **Step 4:** The menu is `<details class="burger">` shown at 860px and below, a card dropping under the header (`menu-1.html`), holding the header links plus Privacy. It paints above the footer. At 360px and below the header hides its GitHub icon. Scope `disclosure.css` to the FAQ so it does not style the menu. `menu.js` closes the menu after a link is chosen and on Escape.
- [x] **Step 5:** An inline script in `<head>` applies the saved `mg-theme` before the page is drawn, warning on the console if storage cannot be read. `main.js` starts share and hero code only where their elements exist.
- [x] **Step 6:** Run the tests. Expected: PASS. In the browser at 1280, 390 and 320 wide: no sideways scrolling; menu opens with scripts off; tapping Install closes it; switching to Tape Deck and reloading shows no Aurora flash; no console errors.

### Task 5: Privacy page

**Files:** Create `site-src/pages/privacy.html`; modify `scripts/site-build.py`, `site-src/pages/index.html`; add `static/css/sections/privacy-page.css`.

**Interfaces:** The builder passes `privacy` to the page: `{"intro": html, "sections": [{"id": str, "title": str, "html": html}]}`, split at `##` from `PRIVACY.md`, rendered with `MarkdownIt("commonmark", {"html": False})`. Section ids are the lowercased title with spaces as hyphens.

- [x] **Step 1:** Add failing checks: `privacy/index.html` has one section per `##` in `PRIVACY.md` and as many `<li>` in the content as `PRIVACY.md` has bullets; `&lt;job-id&gt;` appears escaped; home's "See the full privacy notes" points to `privacy/`.
- [x] **Step 2:** Run. Expected: FAIL.
- [x] **Step 3:** Build the page as `privacy-b.html`: one column, intro, three cards, then one card per section. Card copy: "No account" / "Nothing to sign up for.", "No telemetry" / "No analytics, no tracking.", "On your Mac" / "History and logs stay local."
- [x] **Step 4:** Run the tests. Expected: PASS.

### Task 6: Help page

**Files:** Create `site-src/data/help.json`, `site-src/pages/help.html`, `static/css/sections/help.css`, `static/js/help.js`, `scripts/tests/test_site_help.sh`; modify `scripts/site-build.py`, `static/js/main.js`.

**Interfaces:** `help.json` is `[{"group": str, "entries": [{"id": str, "messages": [str], "meaning": str, "steps": [str]}]}]`. Each message is rendered in an element with `class="msg"`; each entry has `id="{id}"`.

- [x] **Step 1:** Write `test_site_help.sh`. It reads the sentences from `Sources/GrabberKit/Download/FailurePresentation.swift` (`fixedSentences`, without `bot_check`, which a failed row never shows), `Sources/GrabberKit/Cookies/SignInCopy.swift` and `Sources/App/Rows/BotCheckCopy.swift`, expanding `\(site)` to `YouTube` and `This site` and `\(first)` to `Try again` and `Try turning off your VPN`. It fails on any other interpolation or when a source yields no sentence. It asserts the set of `.msg` texts in the built page equals that set, and on failure prints the missing and extra sentences.
- [x] **Step 2:** Run. Expected: FAIL, no Help page.
- [x] **Step 3:** Write the entries. A group is one `help-c.html` row list; an entry with variants (sign-in, bot check) shows each as its own `.msg` line.

| id | Group | Steps the user can take |
| --- | --- | --- |
| `private`, `age-restricted` | Sign-in | If the row offers **Restart with sign-in**, use it. Otherwise choose your browser in Preferences → Sign-in & cookies, remove the row and add the link again. |
| `sign-in-unreadable` | Sign-in | Choose another browser in Preferences → Sign-in & cookies, then **Retry**. |
| `passcode-required`, `passcode-rejected` | Sign-in | Use **Enter passcode**; check it with the host. |
| `bot-check` | The site | Wait, then **Retry**; turn off your VPN; sign in if the row offers it. |
| `rate-limited` | The site | Wait a while, then **Retry**. |
| `region` | The site | Nothing to change in the app. |
| `unavailable` | The site | **Open in browser** to see whether it still exists. |
| `no-video`, `quality` | The site | **Retry** later; or add the link again with another quality. |
| `youtube-check` | The site | Quit and reopen MediaGrabber; Preferences → Diagnostics → **Run check**. |
| `offline`, `ended-early` | Your connection | Check the network, then **Retry**. |
| `disk-full` | Your Mac | Free space, then **Retry**. |
| `folder` | Your Mac | Choose another **Downloads folder** in Preferences, then **Retry**. |
| `reinstall` | Your Mac | Download MediaGrabber again and replace the app. |

The page ends with "Still stuck?", which covers any message not listed: Preferences → Diagnostics → **Share diagnostic bundle**, then report the problem (`https://github.com/Mshardul/MediaGrabber/issues`).

- [x] **Step 4:** `help.js` opens the entry named in the address, on load and when the fragment changes.
- [x] **Step 5:** Run both tests. Expected: PASS. In the browser: `help/#private` opens that entry below the header; entries open with scripts off; no sideways scrolling at 320.

### Task 7: About the developer

**Files:** Create `site-src/pages/about.html`, `static/css/sections/about.css`, `static/js/mail.js`, `static/assets/developer.webp`; modify `static/js/main.js`, `scripts/tests/test_site_build.sh`.

- [x] **Step 1:** Add failing checks: `about/index.html` holds the heading and all four paragraphs of the spec word for word; links to `https://mshardul.github.io/`, `https://www.linkedin.com/in/mshardul/`, `https://github.com/Mshardul`, `https://medium.com/@mshardul`; no built HTML holds `shardullingwal94@gmail.com`.
- [x] **Step 2:** Run. Expected: FAIL.
- [x] **Step 3:** Download `https://mshardul.github.io/_astro/profile.B6k8J5tt_kNBPt.webp` (640×643) to `developer.webp`.
- [x] **Step 4:** Build as `dev-w3.html`: left column (photo 210px high, `object-position: 50% 22%`; facts; one row of icons), right column (heading, letter, signed "Shardul"); one column at 860px and below. Facts: Based in "Dehradun, India (UTC+5:30)"; Day job "Backend engineer"; Also building "Web apps, Mac apps, Chrome extensions"; Writes on "Medium"; Off work "Chess, badminton, sudoku, scooter rides, mountains"; Reads "Books of all sorts, and poetry". Icons: Email, Portfolio, LinkedIn, GitHub, Medium, each with `aria-label` and `title`; take the SVG shapes from `dev-w3.html`.
- [x] **Step 5:** The email icon links to the portfolio until `mail.js` replaces its address with `mailto:` built from `['shardullingwal94', 'gmail.com'].join('@')`.
- [x] **Step 6:** Run the tests. Expected: PASS. In the browser: icons in one row at 320; email link is `mailto:` with scripts on, portfolio with scripts off.

### Task 8: Not found page

**Files:** Create `site-src/pages/404.html`, `static/css/sections/not-found.css`; modify `scripts/tests/test_site_build.sh`.

- [x] **Step 1:** Add failing checks: `404.html` exists; every local `href` and `src` in it starts with `/MediaGrabber/`; it links to home and Help.
- [x] **Step 2:** Run. Expected: FAIL.
- [x] **Step 3:** Build as `404-l.html`: "4", the spinning app mark, "4" (read aloud as "404"); "Nothing here."; "This page doesn’t exist."; buttons "Go to the home page" and "Get help".
- [x] **Step 4:** Run the tests. Expected: PASS. Serve the build under a `MediaGrabber/` folder and open `MediaGrabber/a/b/404.html`: styles, theme switch and links work.

### Task 9: Sharing tags, documents and final checks

**Files:** Modify `site-src/layout.html`, `docs/release-checklist.md`, `docs/development.md`, `scripts/tests/test_site_build.sh`.

- [x] **Step 1:** Add failing checks: each page has its own `<title>` and description; `og:url` equals its address; `og:image` is the share card. Titles: "MediaGrabber: free Mac app", "Help · MediaGrabber", "Privacy · MediaGrabber", "About the developer · MediaGrabber", "Page not found · MediaGrabber".
- [x] **Step 2:** Run, implement, run again. Expected: FAIL, then PASS.
- [x] **Step 3:** Release checklist: the product-page comparison also covers Help; the publishing check reads the built folder.
- [x] **Step 4:** Run `make fix`, then `make test`. Expected: both pass. Run `site-check.py --publishing build/site`. Expected: fails only on the six install pictures until the maintainer adds them.
- [x] **Step 5:** Look through every page in both themes at 1280 and 390, and hand it to the maintainer to accept.
