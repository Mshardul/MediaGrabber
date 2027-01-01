# Developing MediaGrabber

People who use the app should follow [the README](../README.md). This page is for building it. The rules for changing it are in [AGENTS.md](../AGENTS.md).

MediaGrabber is a macOS app in a Tuist-generated project. It has two main targets: `GrabberKit` (headless SPM-style framework, no SwiftUI) and `MediaGrabber` (thin SwiftUI app over it). `Project.swift` also defines the `ShareExtension` target, the `TestSupport` framework and two unit-test targets.

## Documents

- `tickets.md` is the work board; its rules (ids, columns, status moves, the predefined type / component / epic lists) are in `ticket-setup.md`, beside it. `roadmap.md` is a short overview of releases and epics, written from the tickets. `future-ideas.md` holds distant ideas with no ticket yet. How to use them: [planning.md](planning.md).
- `audit/report/` holds pending audit reports; finished ones move to `audit/report/archived/`.
- Specs are in `docs/superpowers/specs/`. The parent design, [2026-08-28-youtube-downloader-mac-design.md](superpowers/specs/2026-08-28-youtube-downloader-mac-design.md), is a living document. Plans are in `docs/superpowers/plans/`. Each folder has an `archived/` folder for built work.

## Build and run

```bash
brew install mise
mise install
make venv
make
```

`make build` and `make test` run through `scripts/buildlog`, so they need the venv; [Checks and the commit hook](#checks-and-the-commit-hook) says what `make venv` needs. They print one line as each stage starts and a short result, and save the full output, warnings included, to `build/logs/build.log` or `build/logs/test.log`. A stage that prints nothing for 600 seconds is stopped; `MG_STAGE_IDLE_TIMEOUT` sets another number of seconds.

`make` fetches the bundled tools (the first run compiles ffmpeg and takes a while), rebuilds, replaces `/Applications/MediaGrabber.app`, and opens it. Run it again to replace the copy that is already running.

Extra copies in the launcher: `make reinstall` removes every copy and installs one from local source (`CONFIG=Release` optional). `make remove-copies` only removes. Neither touches saved data or downloads.

Run `mise exec -- tuist generate --no-open` after adding or removing files.

A build you compile yourself is not quarantined. A copy downloaded from a release is. See the README for **Open Anyway**.

## Test

```bash
make test
make test ONLY=AppUnitTests/SomeSuite
```

`make test` runs the plugin tests and the script tests, generates the Tuist project, then runs the unit tests. It shows how many tests each of the three ran, and a stage that runs none fails. It installs no Python packages, so run `make venv` first (see below). `make scripts-test` runs every `scripts/tests/test_*.sh` on its own. One suite is `ONLY=Target/Suite`, for example `make test ONLY=GrabberKitTests/<SuiteName>` or `make test ONLY=AppUnitTests/<SuiteName>`.

- Do NOT use `tuist test` when debugging — its output filtering hides compiler errors. `tuist test` is fine in CI where a pass/fail is all that matters.
- The `MediaGrabber` scheme only exists because `AppUnitTests` depends on it; the workspace-wide scheme is `MediaGrabber-Workspace`.
- `MediaGrabber-Workspace` is defined explicitly in `Project.swift` (not auto-generated) so it can carry code coverage for `GrabberKit` + `MediaGrabber`.

## Screenshots

```bash
make screenshots
make screenshots FLOW=onboarding THEME=aurora
make screenshots SCENE=<name>
```

`make screenshots` builds and installs a Debug build, which force-quits a running MediaGrabber, then runs the app on dummy data and writes `screenshots/<time>/<theme>/<scene>.png` for every page and UI state in both themes. `<time>` is the run's start in seconds since 1970 (`date -r <time>` shows it as a date), so each run keeps its own folder and none replaces another; delete old ones when you no longer need them. The run uses a temporary home, so it does not touch your queue, settings or logs, and it removes that home and its settings when it ends. Each screen shows `[n/total]` as it starts and then a tick or a cross with the reason. A failed screen does not stop the others; the run ends with a table of the results and fails if any screen did. `FLOW`, `THEME` and `SCENE` narrow the run and can be combined. The flows are `onboarding`, `home`, `table`, `popovers`, `overlays` (playlist picker, sheets, banners, alerts, chip dialogs, dialogs), `preferences`, `about` and `showcase`. The `showcase` flow takes the README pictures and runs only when asked for (`make screenshots FLOW=showcase`); copy the ones the README uses into `docs/screenshots/`. Scene names are in `Sources/App/Screenshots/Scenes/`.

The app takes pictures of its own windows only, so no Screen Recording permission is needed. It needs macOS 14.4 or later. You can use other apps while it runs: the tour stays behind them. Do not click or close its window. To draw that window as active it overrides private macOS methods, so look through the images after a macOS update. Relaunch the normal app afterwards with `make`.

## Checks and the commit hook

Set up once. You need Python 3.15, which `.python-version` pins (`brew install python@3.15`), and `pre-commit` (`brew install pre-commit`).

```bash
mise install
make venv
pre-commit install
```

`make venv` stops with a message if Python 3.15 is not installed, or if an existing `.venv` uses another version. It does not replace that `.venv`; move or delete it yourself, then run `make venv` again.

| Command          | Files   | Edits files |
| ---------------- | ------- | ----------- |
| `make fix`       | Changed | Yes         |
| `make check`     | Changed | No          |
| `make fix-all`   | All     | Yes         |
| `make check-all` | All     | No          |

Changed files are those that differ from the last commit, plus new files that are not ignored. The output is short, and the full log is `build/logs/checks-<command>.log`. When a changed file is under `docs/mockups/`, these commands also run the mockup checker (`check.py`); the two that edit files rebuild the pages first.

`pre-commit install` adds the commit hook. The hook runs the same checks on staged files, with no build and no tests. It fixes what it can but never stages the fixes: if it edits a file or finds something it cannot fix, the commit stops so you can review, stage and commit again. If its edits are rolled back because they overlap unstaged changes, run `make fix`. The hook also needs `mise` on `PATH`.

## Toolchain

- `mise` pins tuist, swiftformat, swiftlint, shellcheck, shfmt and periphery (macOS only) to exact versions in `.mise.toml`. Don't run `mise use <tool>@latest` — it rewrites the pin.
- Xcode is pinned in `.xcode-version` (currently `26.3`, the newest on the macos-15 CI image). tuist 4.205.0's `ProjectDescription` is built for the Swift 6.2 SDK — Xcode < 26 fails `tuist generate` with a compiler/SDK mismatch. Any local Xcode 26.x works; `xcodes select "$(cat .xcode-version)"` to match CI exactly.

## Dead code

`make dead-code` runs Periphery to find unused Swift code. It fetches the tools, generates the project, builds the app and tests into `build/`, runs Periphery on that index with `--skip-build --index-store-path --skip-schemes-validation`, and removes the built app and its Launch Services entry. It is run on demand and is not part of the check commands, pre-commit, or definition of done.

## Fonts and bundled resources

- Aurora uses Sora, IBM Plex Sans (Regular, Medium, SemiBold), and JetBrains Mono. Tape Deck uses Bricolage Grotesque (Regular, Bold, ExtraBold), DM Sans (Regular, Medium, Bold), and DM Mono (Regular, Medium). Inter stays vendored. All live under `Resources/Fonts/<Family>/` and are registered via `ATSApplicationFontsPath` in `Project.swift`'s `infoPlist`. Each family's OFL license is alongside its font file (`<Family>/<Family>-OFL.txt`) — filenames are family-prefixed because Tuist flattens `resources:` globs into one `Contents/Resources/` directory, so bare `OFL.txt` files would collide.
- `ATSApplicationFontsPath` is `"."` (the bundle's `Resources/` root), not a `Fonts` subdirectory — the same flattening means the font files land directly in `Resources/`, not `Resources/Fonts/`.
- `Resources/Tools` and `Resources/Shield` are `.folderReference`s, not globs: `ManagedTools` resolves `Tools/yt-dlp` and `Shield/server/build/main.js`, and the Shield server needs its tree intact.

## Where the app writes

- Downloads default to `~/Downloads`. Change one destination in the runway, or the default in **Preferences → Downloads**.
- `~/Library/Logs/MediaGrabber/app.log` is the app log. `jobs/<job-id>.log` is one download transcript. Read the probe events (`probe.attempt`, `probe.process`) first when a link fails: they name the YouTube client tried, the exit code and the downloader's own error lines. See [PRIVACY.md](../PRIVACY.md).
- `~/Library/Application Support/MediaGrabber/` holds the queue, history, and column layout. Relaunch restores the queue.
- The downloader ships inside the app at a pinned version and is never replaced at run time.
- Set `MG_HOME` to an absolute folder to run the app against a fake home: its `Library` and `Downloads` folders and its own preferences domain replace the real ones, so nothing of the real data is touched.

## Debug flags

Debug builds only: `-MGForceOnboarding`, `-MGResetState`, `-MGConcurrencyCap N`.

## Release

- Versions are manual SemVer, pre-1.0. `make release-patch` / `release-minor` / `release-major` computes the next version from the latest `vN.N.N` tag, runs the dry run via `gh workflow run release.yml`, prints [release-checklist.md](release-checklist.md), requires a literal `yes`, then confirms, tags and pushes. Bare `make release` errors. `make release-dry-run VERSION=X.Y.Z` runs the pipeline through CI, building and signing without publishing. `make release-overwrite VERSION=X.Y.Z` replaces an already published release after a confirmation. `make site-deploy` publishes a fix to the product page. `make e2e` builds Release, signs, and runs `scripts/e2e/run.sh` end-to-end.
- Release scripts live in `scripts/release/` (`derive-version`, `verify-app`, `package-dmg`, `verify-dmg`, `sign-update`, `check-signature`, `publish-release`, `check-feed`), plus `scripts/release-assets.sh` and `scripts/e2e/run.sh`; `release-notes/X.Y.Z.md` is required before a version is accepted; [release-checklist.md](release-checklist.md) is the pre-release checklist.
- `package-dmg` copies the disk image to `MediaGrabber.dmg`, the name the product page downloads, and adds the source files that `scripts/tools.lock` marks `mirror`. It takes each from the download cache that `scripts/fetch-tools.sh` fills (`build/tool-src`, or under `MG_TOOLS_OUT`), whose paths `scripts/tool-cache.sh` alone defines. A cached file is used only if it matches the pinned checksum; otherwise the file is downloaded and checked the same way, and the output says which happened and why. A new `mirror` row needs its cache path there, or a script test fails.
- The **tag** is `vX.Y.Z`; every derived string (`MARKETING_VERSION`, DMG name, `bump-version.sh` I/O) is the bare `X.Y.Z`.
- The build reads the version from `TUIST_MG_VERSION` (unset → `0.0.0`); the release workflow exports it before `tuist generate`.
- A tag push runs `.github/workflows/release.yml`. Its steps, in order: `derive-version`, a main-ancestor check, `scripts/fetch-tools.sh`, the build, `scripts/sign-app.sh`, `verify-app`, `scripts/e2e/run.sh` with `MG_E2E_LAUNCH=1`, `package-dmg`, `verify-dmg`, `sign-update`, `check-signature`, `publish-release` (which ends with `check-feed`), then a start of `pages.yml` on `main`. Steps named without a path are scripts in `scripts/release/`; the main-ancestor check and the build are written in the workflow itself. The update feed is the latest release's `appcast.xml` at `https://github.com/Mshardul/MediaGrabber/releases/latest/download/appcast.xml`. `.github/workflows/ci.yml` runs the checks and tests (see below); `.github/workflows/pages.yml` builds the product site from `site-src/` into `build/site/`, checks it and deploys that, and nothing else; a push does not publish it, only the release workflow and `make site-deploy` do. Both fail while the page has a dead link, a missing file or a placeholder picture. The public EdDSA key is the repo variable `MG_SPARKLE_PUBLIC_KEY` (`TUIST_SPARKLE_PUBLIC_KEY` at generate time). The private key is the secret `SPARKLE_EDDSA_PRIVATE_KEY` and is never committed. Generate the pair once with Sparkle's `generate_keys`; without the secret, a publish fails and a dry run skips signing; with it, a dry run signs too.
- To test the release path without publishing: `make release-dry-run VERSION=X.Y.Z`, or Actions tab → release → Run workflow → set `version`, tick `dry_run`.
- The product site is written in `site-src/` (Jinja templates, `PRIVACY.md`, `site-src/data/help.json` and static files) and built by `scripts/site-build.py`; `make site` builds it and serves it on this Mac. `make fix` formats and lints its templates with djLint (settings in `.djlintrc`), but does not format its styles and scripts; `pre-commit run prettier-site --all-files` does, and the `docs-format` workflow checks it.
- Xcode is pinned in `.xcode-version` (single source of truth): the test and release jobs read it into a step output for `setup-xcode`, and `xcodes` reads it locally. A bump edits that one file. A weekly scheduled CI run tests against Xcode `latest` so a retired pin surfaces out of band.
- CI runs for pushes to `main`, pull requests and the weekly schedule, so a branch without a pull request is not checked. The check job runs on Ubuntu, so it does not wait on a macOS runner: it runs the check script's tests and `make check-all`. The macOS test job runs the plugin tests, the other script tests (`make scripts-test SCRIPT_TEST_ARGS="--exclude test_checks.sh"`) and the app tests. Locally, `make scripts-test` and `make test` run every script test.
- Each job that uses `mise` lists its tools in the action's `install_args`: SwiftFormat, SwiftLint, ShellCheck and shfmt for the check job, Tuist for the test and release jobs. Versions stay in `.mise.toml`. `MISE_AUTO_INSTALL=false` stops `mise exec` from installing the rest, so a step that needs another tool fails until the tool is added to its job's list.
- Notarization, real Developer ID signing, and hardened runtime are not wired — the release workflow's sign step marks where they slot in.
- `scripts/create-dmg` is vendored (andreyvit) at a pinned SHA with one local patch (support-dir path); see `scripts/support/PROVENANCE`.

How the pieces fit: [architecture.md](architecture.md) and [state-flow.md](state-flow.md). What is left to ship: [roadmap.md](../roadmap.md).

### A release that only bumps the downloader

The `yt-dlp-pin` workflow runs daily and fails when the pin in `scripts/tools.lock` is behind the latest yt-dlp release; `bash scripts/check-yt-dlp-pin.sh` asks the same question locally. When it fails, ship a patch release the same day:

1. In `scripts/tools.lock`, set the new version, address and checksum on the `yt-dlp` line, and the same version and the license checksum on the `yt-dlp-license` line. The checksum is in `SHA2-256SUMS` on the yt-dlp release page (`yt-dlp_macos`).
2. Run `make test`, then `make`, and download one YouTube video with the app.
3. Write `release-notes/X.Y.Z.md` naming the downloader version, and nothing else.
4. Run `make release-patch`.

Put no other change in this release, so it needs no more checking than the downloader does.
