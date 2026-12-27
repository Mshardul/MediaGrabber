# Product Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Turn the draft in `site/` into the real product page, published with the first release.

**Architecture:** Plain static files: one `index.html` with all the text, CSS split into tokens, base, components and sections, and small ES modules. A Python checker run by a script test guards links, files and the download name; the release workflow publishes the page.

**Tech Stack:** HTML, CSS, ES modules, Bash, Python (`.venv`), GitHub Actions, Prettier 3.9.10 (already pinned).

**Spec:** [docs/superpowers/specs/2026-12-27-product-page-design.md](../specs/2026-12-27-product-page-design.md)

## Global Constraints

- No git commands. Each task ends at its gate and is handed to the user.
- `make` only; never `xcodebuild` directly.
- No build step, framework or new package for the site.
- Comments are one line, only to explain why, in every language.
- No phase or ticket references in code or page copy.
- Never fail silently: every `catch` handles or logs.
- Python runs as `.venv/bin/python`.
- Both themes (Aurora, Tape Deck), the draft's look and its section order are kept.
- A panel never shows a control or state the app does not have.
- Download address: `https://github.com/Mshardul/MediaGrabber/releases/latest/download/MediaGrabber.dmg`.
- Repository address: `https://github.com/Mshardul/MediaGrabber`. Privacy link: `https://github.com/Mshardul/MediaGrabber/blob/main/PRIVACY.md`.
- Page address: `https://mshardul.github.io/MediaGrabber/`.
- Every task's gate includes `make fix` and `make test` passing.

## Review Focus

1. Scripts off or blocked: all text is visible and the hero shows a filled window, not an empty one.
2. The visitor closes the share sheet: nothing is copied and no error shows.
3. A Mac with a narrow browser window still gets the download button, not the phone button.
4. Browser storage blocked: the theme switch still works and the failure is logged.
5. Reduced motion turned on: every panel shows its final state and there is no Replay.

---

### Task 1: Page publishes from the release, not from a push

Comes first so later work on `site/` cannot go public early.

**Files:**

- Create: `scripts/tests/test_pages_publish.sh`
- Modify: `.github/workflows/pages.yml`, `.github/workflows/release.yml`, `docs/development.md:109-114`

- [x] **Step 1: Write the failing test** `test_pages_publish.sh`, in the `ok`/`FAIL` style of `test_release_assets.sh`, with these assertions:
  - `pages.yml` has `workflow_dispatch:` and no `push:` line.
  - `release.yml` contains `gh workflow run pages.yml --ref main`, on a later line than `publish-release.sh`.
  - `release.yml` grants `actions: write`.
  - The step running that command carries the same `if:` as `Publish release`.
- [x] **Step 2: Run** `bash scripts/tests/test_pages_publish.sh`. Expected: FAIL.
- [x] **Step 3: Edit the workflows.** Remove the `push` trigger from `pages.yml`. In `release.yml` add `actions: write` to the job's permissions and, after `Publish release`, a step `Publish the product page` with `GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}`.
- [x] **Step 4: Update `docs/development.md`:** the release workflow starts `pages.yml` after publishing; a push does not publish; `make site-deploy` publishes a page fix.
- [x] **Step 5: Gate.** The test passes; `make fix` and `make test` pass.

### Task 2: Releases carry `MediaGrabber.dmg`

**Files:**

- Modify: `scripts/release-assets.sh` (`allowed`), `scripts/release/package-dmg.sh`, `docs/development.md`
- Test: `scripts/tests/test_release_assets.sh`, `scripts/tests/test_package_dmg.sh`, `scripts/tests/test_publish_release.sh`

**Interfaces:**

- Produces: `release-assets.sh allowed <version>` includes the line `MediaGrabber.dmg`.

- [x] **Step 1: Update the tests to the new intended assets.**
  - `test_release_assets.sh`: add `MediaGrabber.dmg` to `expected`.
  - `test_package_dmg.sh`: `SHA256SUMS` has 5 lines (both image names and three sources), and `cmp "$assets/MediaGrabber-0.1.0.dmg" "$assets/MediaGrabber.dmg"` succeeds.
  - `test_publish_release.sh`: add `MediaGrabber.dmg` to the touched assets and to every `$state/assets` list, including the wrong-list case, which must still miss only the source file.
- [x] **Step 2: Run** the three tests. Expected: FAIL.
- [x] **Step 3: Implement.** Add the name to `allowed`; in `package-dmg.sh` copy the versioned image to `$assets/MediaGrabber.dmg` before `SHA256SUMS` is written. `appcast.xml` keeps the versioned address.
- [x] **Step 4: Gate.** The three tests pass; `make fix` and `make test` pass.

### Task 3: Page checker

**Files:**

- Create: `scripts/site-check.py`, `scripts/tests/test_site.sh`

**Interfaces:**

- Produces: `.venv/bin/python scripts/site-check.py <site-dir>`; exit 0 when clean, otherwise 1 with one `file: problem` line each on stderr.

- [x] **Step 1: Write `test_site.sh`** with temporary fixture sites. One clean fixture exits 0. Each of these exits 1 and names the problem:
  - `href="#"` and `href=""`
  - `href="#nowhere"` with no element of that id
  - a missing local file in `src`, `href`, a CSS `url()` or a JS `import`
  - a link ending `/releases/latest/download/X.dmg` where `release-assets.sh allowed 0.0.0` has no `X.dmg`
  - an `og:image` under the page address whose file is missing, or is not a 1200×630 PNG
- [x] **Step 2: Run** `bash scripts/tests/test_site.sh`. Expected: FAIL (no checker).
- [x] **Step 3: Implement** with the standard library only (`html.parser`, `re`, and the PNG header for the size). `data:` and other web addresses are skipped.
- [x] **Step 4: Gate.** The test passes; `make fix` and `make test` pass. The real `site/` is added to the test in Task 9.

### Task 4: Split the draft into files, with Prettier

No visible change.

**Files:**

- Create: `site/css/tokens.css`, `site/css/base.css`, `site/css/components/{button,switch,panel,row,pill,step,disclosure}.css`, `site/css/sections/{header,hero,banner,how,features,privacy,install,faq,footer}.css`, `site/js/{main,theme,motion}.js`
- Modify: `site/index.html`, `.pre-commit-config.yaml`, `.prettierrc.json`, `.github/workflows/docs-format.yml`, `docs/development.md`

**Interfaces:**

- Produces: `theme.js` exports `initTheme(button, label)`; `motion.js` exports `initMotion(root)`; `main.js` is the only `<script type="module">`.

- [x] **Step 1: Capture the draft** at 1280×800 and 390×844, both themes, full page, into the scratchpad. Serve with `.venv/bin/python -m http.server -d site` (modules do not load from `file://`).
- [x] **Step 2: Split.** Move every rule to one file, linked in the order tokens, base, components, sections. Only `tokens.css` holds colour, font, radius and shadow values. No inline `style` or script remains.
- [x] **Step 3: Fix the silent `catch`** around `localStorage` in `theme.js`: `console.warn` with the error.
- [x] **Step 4: Add Prettier for the site.** A second local hook `prettier-site` in `.pre-commit-config.yaml` (`files: ^site/.*\.(html|css|js)$`, same pinned version), a `.prettierrc.json` override `printWidth: 120` for `site/**`, and the `site/**` paths plus a step for the hook in `docs-format.yml`. Say in `docs/development.md` that `make fix` does not format the site and `pre-commit run prettier-site --all-files` does.
- [x] **Step 5: Run** `pre-commit run prettier-site --all-files` twice. Expected: the second run passes. If `pre-commit` is not installed, ask the user.
- [x] **Step 6: Gate.** New captures match Step 1; with storage blocked the switch works and one warning is logged; `make fix` and `make test` pass.

### Task 5: Links, copy and sharing tags

**Files:**

- Modify: `site/index.html`, `site/css/sections/{header,hero,privacy,footer}.css`, `docs/release-checklist.md`

- [x] **Step 1: Remove** the mockup notice and the "placeholder window" pill.
- [x] **Step 2: Links.** Hero and footer **Download for Mac** go to the download address. Under the hero button: "First time? macOS needs one extra step." linking `#first-launch`, an id on the first-launch block. **Source code** links to the repository in header and footer. "See the full privacy notes" goes to the privacy link. Brand links go to `./`.
- [x] **Step 3: Privacy section,** exactly:

  > **No account. No tracking.** Your list, history and logs stay on your Mac. MediaGrabber goes online to:
  >
  > - get what you ask for, from the site it's on
  > - check that downloading works, using a public test video
  > - ask GitHub for app updates (you can turn this off) and for a small list that keeps YouTube downloads working (always on)
  >
  > While the app is in front, it looks up links you copy. You can turn that off.

- [x] **Step 4: Head tags:** `description` and `og:description` "Save video or audio from a link. No account."; `og:title` "MediaGrabber: free Mac app"; `<title>` the same; `og:url` the page address; `og:image` `https://mshardul.github.io/MediaGrabber/assets/share-card.png`; `twitter:card` `summary_large_image`.
- [x] **Step 5: Release checklist.** Item 1 says to open **System Settings → Privacy & Security** and choose **Open Anyway** (not right-click). Add an item: compare each panel and privacy sentence on the page with the app.
- [x] **Step 6: Gate.** `grep -c 'href="#"' site/index.html` prints `0`; `make fix` and `make test` pass.

### Task 6: Phone button

**Files:**

- Create: `site/js/share.js`
- Modify: `site/index.html`, `site/js/main.js`, `site/css/components/button.css`

**Interfaces:**

- Produces: `initShare(button, status, url)`; `status` is an element with `role="status"`.

- [x] **Step 1: Implement.** Label **Send to my Mac**. On click: `navigator.share({url})`; an `AbortError` does nothing; with no share support or any other failure (logged), `navigator.clipboard.writeText(url)` and status "Link copied. Open it on your Mac."; if that fails (logged), status "Open this address on your Mac: <url>".
- [x] **Step 2: Show it** only under `(max-width: 720px) and (pointer: coarse)`; otherwise the download button shows. With scripts off, a phone sees the sentence "Open this page on your Mac to download."
- [x] **Step 3: Verify in the browser** at 390×844 with `navigator.share` and `clipboard` stubbed: success shows no status; `AbortError` shows none and copies nothing; no share shows the copied text; both failing shows the address. A desktop browser at 600 wide shows the download button.
- [x] **Step 4: Gate.** `make fix` and `make test` pass.

### Task 7: Panels and motion

**Files:**

- Create: `site/js/hero-story.js`
- Modify: `site/index.html`, `site/js/{main,motion}.js`, `site/css/components/{panel,row}.css`, `site/css/sections/{hero,banner,features}.css`

**Interfaces:**

- Consumes: `initMotion(root)`.
- Produces: `initHeroStory(panel, replayButton)`.

- [x] **Step 1: Capture the app** with `make screenshots`. Model on `home-video`, `table-downloading`, `picker-playlist`, `table-playlist-open`, `popover-type`, `popover-format`. If a scene and this plan disagree, the app wins.
- [x] **Step 2: Redraw the panels** per the spec's table. The audio panel shows the app's menus, not segmented switches. The sign-in panel keeps the sentence from `Sources/GrabberKit/Cookies/SignInCopy.swift` word for word.
- [x] **Step 3: Hero story.** The HTML itself holds the filled state (link and title). The script plays pick, Grab, progress, Saved once, within 5 s, stays on Saved and then shows **Replay**.
- [x] **Step 4: Other motion.** `initMotion` plays banner, stickers, spinning marks, halo and feature panels for at most 5 s each time they come into view, then they rest on their final frame. Pointer tilt and glow stay.
- [x] **Step 5: Verify in the browser:** 10 s after load `document.getAnimations()` has nothing running; with reduced motion emulated, final states show and Replay is hidden; with scripts off, all text and a filled hero show.
- [x] **Step 6: Gate.** `make fix` and `make test` pass. The user looks over the panels and approves them.

### Task 8: Share card and install pictures

**Files:**

- Create: `scripts/site/share-card.html`, `site/assets/share-card.png`, `site/assets/install/{1-disk-image,2-drag,3-first-launch,4-cannot-check,5-open-anyway,6-confirm}.png`
- Modify: `site/index.html`, `site/css/sections/install.css`

- [x] **Step 1: Share card.** `share-card.html` is 1200×630, Aurora: logo and name, "Paste a link. Grab the media.", "Free for Mac", and a small app window large enough to read at 254 px wide. Screenshot it at that size to `site/assets/share-card.png`. The user approves it.
- [x] **Step 2: Ask the user to take the six captures.** Give these steps, from the repository root: run `make CONFIG=Release`; then

  ```bash
  out="$(mktemp -d)"
  bash scripts/release/package-dmg.sh /Applications/MediaGrabber.app 0.1.0 "$out"
  xattr -w com.apple.quarantine "0081;$(printf %x "$(date +%s)");Safari;" "$out/MediaGrabber.dmg"
  open "$out"
  ```

  Then quit MediaGrabber, open the image, drag to Applications (replacing the copy), open it, and capture each screen with ⇧⌘4 then Space, saved under the six names. If macOS shows no warning, stop and report it.

- [x] **Step 3: Place them.** Replace the six dashed boxes with `<img>` carrying real `width`, `height`, `loading="lazy"` and alt text saying what the screen shows. Check no capture shows a user name or personal file.
- [x] **Step 4: Gate.** `make fix` and `make test` pass.

### Task 9: Guard the real page

**Files:**

- Modify: `scripts/tests/test_site.sh`, `roadmap.md`

- [x] **Step 1: Add** the case "the committed `site/` passes `site-check.py`".
- [x] **Step 2: Run** `bash scripts/tests/test_site.sh`. Expected: PASS; fix the page, not the test, if it fails.
- [x] **Step 3: Update** the `product-page` line in `roadmap.md` to name the spec.
- [x] **Step 4: Full check:** captures at 1280×800 and 390×844 in both themes; keyboard reaches every control with visible focus; text contrast is at least 4.5:1.
- [x] **Step 5: Gate.** `make fix` and `make test` pass. Set mg-222 to `completed` once the user accepts the page. The page goes public when 0.1.0 is released.
