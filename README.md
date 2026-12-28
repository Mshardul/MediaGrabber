# MediaGrabber

Paste a link, keep the video or just the sound. MediaGrabber is a Mac app: no browser extension, no web page full of ads, and your downloads stay on your Mac.

[**Download for Apple Silicon**](https://github.com/Mshardul/MediaGrabber/releases/latest)

![A checked link with its quality, language and folder choices, above the list of downloads](docs/screenshots/home.png)

## What you get

- **See it before you grab it.** Title, length and the file name it will be saved as.
- **Your choice of output.** Pick a video quality or take the audio as M4A or MP3, and choose the audio language when a video offers several.
- **Several at once.** Pause, cancel or restart any download, or move one to the front.
- **Playlists.** Paste one and pick which items to keep.
- **Plain answers when something fails.** Each failure says what happened and what to do next.
- **Sign-in only when a site needs it,** using the browser you are already signed in to.

![The list of downloads, with progress, speed and time left](docs/screenshots/downloads.png)

## Two looks

Aurora is dark and quiet. Tape Deck is warm and tactile.

![The list of downloads in the Tape Deck look](docs/screenshots/downloads-tape-deck.png)

## Defaults that stay out of your way

Keep the last choice, or fix a folder, quality, language and file name once.

![Download preferences](docs/screenshots/preferences.png)

## Download

[Download MediaGrabber](https://github.com/Mshardul/MediaGrabber/releases/latest)

Take `MediaGrabber-N.N.N.dmg` from that release.

Apple Silicon Mac, macOS 14 or later.

## Install

1. Open the disk image.
2. Drag **MediaGrabber** onto the **Applications** folder.
3. Eject the disk image and open MediaGrabber from Applications.

The first time you open a downloaded copy, macOS blocks it. Go to **System Settings → Privacy & Security**, choose **Open Anyway** next to the MediaGrabber notice, then confirm when your Mac asks, with your password or Touch ID.

If you opened it from the disk image or from Downloads, the app offers to move itself into Applications. Updates stay off until it lives there.

## Updating

With the app in Applications, it can look for a newer version when it opens and about once a day. Nothing is installed until you accept it.

- **MediaGrabber → Check for Updates…**
- **About → Check for updates**
- **Preferences → Updates** turns the automatic check on or off.

## Uninstall

**Preferences → Advanced → Uninstall…**

Confirm with **Remove MediaGrabber?**. The app and the files it saved are removed. Videos you already downloaded stay where they are.

If you would rather delete those files yourself, they are:

- `~/Library/Application Support/MediaGrabber/`
- `~/Library/Logs/MediaGrabber/`
- `~/Library/Caches/app.mediagrabber.mac/`
- `~/Library/Saved Application State/app.mediagrabber.mac.savedState/`
- `~/Library/Preferences/app.mediagrabber.mac.plist`
- `~/Library/HTTPStorages/app.mediagrabber.mac/` and `app.mediagrabber.mac.binarycookies` beside it
- `~/Library/Cookies/app.mediagrabber.mac.binarycookies`
- `~/Library/Containers/app.mediagrabber.mac.share/`

Then drag MediaGrabber from Applications to the Trash.

## Getting help

**Preferences → Diagnostics → Share diagnostic bundle** sends a report through the Mac share sheet. Logs stay on your Mac unless you share them. [PRIVACY.md](PRIVACY.md) says what they contain.

**Report a problem** — [use the issue form](.github/ISSUE_TEMPLATE/problem-report.yml) to tell us what happened, which site, and the app version. Include a Diagnostics export if you can; it contains logs and health data, no account or cookie data.

## License

MIT.
