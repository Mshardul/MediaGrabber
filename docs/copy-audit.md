# Copy audit

Sentences changed for plain language, plus the sign-in and probe sentences that stayed.

| Surface | Trigger | String | True | Plain | Says what is wrong | Later action |
| --- | --- | --- | --- | --- | --- | --- |
| Row / probe | YouTube bot-check, helper down | YouTube didn't accept this request because the YouTube check stopped working. | yes | yes | yes | Restart on the health chip |
| Row / probe | YouTube bot-check, helper missing | YouTube didn't accept this request. The YouTube check is missing. | yes | yes | yes | Download again on the Tools chip |
| Probe | Downloader missing | The downloader is missing. Downloads can't start. | yes | yes | yes | Download again on the Tools chip |
| Alert | Download saved | <title> saved | yes | yes | yes | Reveal |
| Alert | Download failed | Couldn't save <title> | yes | yes | yes | Restart |
| Alert | Playlist saved | <playlist>: N videos saved | yes | yes | yes | Reveal |
| Alert | Playlist with failures | <playlist>: N of M videos failed | yes | yes | yes | Restart |
| Alert | Link detected | Link detected: <link> | yes | yes | yes | Grab |
| Alert | Lowered download limit still settling | N still running; the new limit applies as they finish | yes | yes | yes | none |
| Alert | Test sign-in works | Your browser's sign-in can be read. | yes | yes | yes | none |
| Alert | Test sign-in fails | Couldn't read your browser's sign-in. Close the browser and try again. | yes | yes | yes | Close the browser |
| Alert | Proxy address refused | That proxy address isn't valid. The last good one is kept. | yes | yes | yes | Fix the address |
| Alert | Sign-in retry needs a browser | Pick a browser to retry <title> with your sign-in. | yes | yes | yes | none |
| Alert | macOS blocks notifications | macOS is blocking MediaGrabber's notifications. | yes | yes | yes | Open System Settings |
| Alert | Report copied | Report copied | yes | yes | yes | none |
| Notifications pane | Empty | No notifications | yes | yes | yes | none |
| Toast | YouTube check restart failed | Couldn't restart the YouTube check. | yes | yes | yes | The health chip stays |
| Health chip | Helper running | YouTube check · on | yes | yes | yes | none |
| Health chip | Helper down | YouTube check · offline | yes | yes | yes | Restart |
| Tools chip | Files missing | This copy of MediaGrabber is damaged | yes | yes | yes | Download again |
| Banner | Helper down | The YouTube check stopped working. Some YouTube downloads may fail or be lower quality. | yes | yes | yes | Restart |
| Diagnostics | Downloader row | Downloader | yes | yes | yes | none |
| Diagnostics | Media tools row | Media tools | yes | yes | yes | none |
| Sign-in | Age-restricted, no browser | This video is age-restricted. Signing in with your browser may let you download it. | kept | yes | yes | Restart with sign-in |
| Sign-in | Age-restricted, browser chosen | This video is age-restricted. Make sure your browser is signed in to an account that can watch it. | kept | yes | yes | Preferences |
| Sign-in | Private, no browser | This video is private. If you have access, signing in with your browser may let you download it. | kept | yes | yes | Restart with sign-in |
| Sign-in | Private, browser chosen | This video is private. Make sure your browser is signed in to an account that has access. | kept | yes | yes | Preferences |
| Probe | Bad link | That doesn't look like a valid link. | kept | yes | yes | none |
| Probe | Unsupported | That site isn't supported. | kept | yes | yes | none |
| Probe | Unavailable | This video isn't available. | kept | yes | yes | none |
| Probe | YouTube refused every client | YouTube isn't offering a downloadable video for this link. | yes | yes | yes | Try again later |
| Probe | Network | No internet connection. | kept | yes | yes | none |
| Probe | Sign-in unreadable | Couldn't read your browser's sign-in. Close the browser and try again. | kept | yes | yes | Close the browser |
| Probe | Cooling | This site is cooling down. Try again in m:ss. | kept | yes | yes | Wait |
| Probe | Paused | This site is paused. Choose Retry now to continue. | kept | yes | yes | Retry now |
| Preferences | Only these sites, empty list | Cookies go nowhere until you add a site. | yes | yes | yes | A later failure can add the site |
| Dialog | Add a site | Use your signed-in browser for YouTube? | yes | yes | yes | Use sign-in |
| Row | YouTube check offline | The YouTube check is offline. | yes | yes | yes | none |
| Quit | Downloader missing | Downloads are paused — the downloader needs reinstalling. Quit anyway? | yes | yes | yes | Quit |
| Launch | App is outside Applications | It can't update itself from this location. Your downloads stay where they are. | yes | yes | yes | Move |
| Updates / About | App is outside Applications | Move MediaGrabber into Applications before it can update itself. | yes | yes | yes | Move on next launch |
| Preferences | Uninstall | Remove MediaGrabber and everything it saved? Your downloaded files stay where they are. | yes | yes | yes | Uninstall |
| Preferences | Uninstall, Trash refused | Everything MediaGrabber saved is gone. Move the app to the Trash yourself. | yes | yes | yes | Reveal in Finder |

Row remarks for a failed download use `FailurePresentation`: the site is limiting speed; not available in your region; private; no longer available; age-restricted and needs a sign-in; no internet; couldn't read the browser's sign-in; disk full; folder isn't writable; kept ending early; downloader needs reinstalling; couldn't verify this request; YouTube isn't offering a downloadable video; picked quality isn't available; YouTube check is offline; recording needs a passcode; passcode didn't work. An unknown failure shows the tool's own sentence, which can still name the downloader. Dialogs cover download again, already queued, file moved, log unavailable, grab this link, couldn't open that link, start this now, remove, cancel playlist, clear sorting, an update is available, and cancel selected. Onboarding steps are Paste a link, Pick a format, and Press Grab. Diagnostics lists the Downloader and Media tools versions as plain facts, and says Not checked yet and Run a health check or copy a report for support.
