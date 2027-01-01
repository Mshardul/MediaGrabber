# Copy audit

Sentences changed for plain language, plus the sign-in and probe sentences that stayed.

| Surface | Trigger | String | True | Plain | Says what is wrong | Later action |
| --- | --- | --- | --- | --- | --- | --- |
| Alert | Download saved | <title> saved | yes | yes | yes | Reveal |
| Alert | Download failed | Couldn't save <title> | yes | yes | yes | Restart |
| Alert | Playlist saved | <playlist>: N videos saved | yes | yes | yes | Reveal |
| Alert | Playlist with failures | <playlist>: N of M videos failed | yes | yes | yes | Restart |
| Alert | Link detected | Link detected: <link> | yes | yes | yes | Grab |
| Alert | Lowered download limit still settling | N still running; the new limit applies as they finish | yes | yes | yes | none |
| Alert | Test sign-in works | Your browser's sign-in can be read. | yes | yes | yes | none |
| Alert | Test sign-in fails | Couldn't read your browser's sign-in. Close the browser and try again. | yes | yes | yes | Close the browser |
| Alert | Proxy address refused | That proxy address isn't valid. | yes | yes | yes | Fix the address |
| Alert | Speed limit refused | Speed limit must be a whole number from 1 to 100000. | yes | yes | yes | Fix the number |
| Alert | Sign-in retry needs a browser | Pick a browser to retry <title> with your sign-in. | yes | yes | yes | none |
| Alert | macOS blocks notifications | macOS is blocking MediaGrabber's notifications. | yes | yes | yes | Open System Settings |
| Alert | Report copied | Report copied. | yes | yes | yes | none |
| Notifications pane | Empty | No notifications | yes | yes | yes | none |
| Alert | YouTube check restart failed | Couldn't restart the YouTube check. | yes | yes | yes | The health chip stays |
| Alert | Check again finds no connection | Still offline. | yes | yes | yes | Check again |
| Alert | Download again can't open the page | Couldn't open the download page. | yes | yes | yes | Copy link |
| Tools chip | Files missing | This copy of MediaGrabber is damaged | yes | yes | yes | Download again |
| Banner | Helper down | The YouTube check stopped working. Some YouTube downloads may fail or be lower quality. | yes | yes | yes | Restart |
| Diagnostics | Downloader row | Downloader | yes | yes | yes | none |
| Diagnostics | Media tools row | Media tools | yes | yes | yes | none |
| Alert | Chosen player removed | The chosen player is gone, so the file opened in the default app. | yes | yes | yes | Choose a player in Preferences |
| Alert | File won't open | Couldn't open that file. | yes | yes | yes | none |
| Alert | Web page won't open | Couldn't open that page. | yes | yes | yes | none |
| Preferences | Chosen player missing | App not found | yes | yes | yes | Choose another player |
| Preferences | Automatic updates | Looks for a newer MediaGrabber release when it opens and once a day. | yes | yes | yes | none |
| Dialog | Share the bundle | Share these files? Zipped into one file. | yes | yes | yes | Share |
| Dialog | Licence text missing | Its text is missing from this copy of MediaGrabber. | yes | yes | yes | none |
| Diagnostics | Before any check | Not checked yet | yes | yes | yes | Run check |
| Diagnostics | Pane subtitle | Check that everything works, and copy the details for a report. | yes | yes | yes | none |
| Diagnostics | Technical details | Always included in the copied report. | yes | yes | yes | none |
| Diagnostics | Logs group | More detail for troubleshooting. | yes | yes | yes | none |
| About | Report a problem | Opens Diagnostics, where you can send a report. | yes | yes | yes | Report a problem |
| Probe | Bad link | That doesn't look like a valid link. | kept | yes | yes | none |
| Probe | Unsupported | That site isn't supported. | kept | yes | yes | none |
| Probe | Cooling | This site is cooling down. Try again in m:ss. | kept | yes | yes | Wait |
| Probe | Paused | This site is paused. Choose Retry now to continue. | kept | yes | yes | Retry now |
| Preferences | Only these sites, empty list | Cookies go nowhere until you add a site. | yes | yes | yes | A later failure can add the site |
| Dialog | Add a site | MediaGrabber will use your browser sign-in for YouTube. | yes | yes | yes | Use sign-in |
| Quit | Quit with downloads unfinished or paused | Unfinished downloads stay in your list for next time. | yes | yes | yes | Quit |
| Launch | App is outside Applications | It can't update itself from where it is now. | yes | yes | yes | Move |
| Updates / About | App is outside Applications | Move MediaGrabber into Applications before it can update itself. | yes | yes | yes | Move to Applications, in the Tools chip |
| Preferences | Uninstall | App data is deleted; downloads stay. N unfinished downloads stop. (one: download stops) | yes | yes | yes | Uninstall |
| Preferences | Uninstall, Trash refused | App data is gone. Move the app to the Trash. | yes | yes | yes | Reveal in Finder |

Dialogs cover download again, already queued, file moved, log unavailable, grab this link, couldn't open that link, start this now, remove, cancel playlist, clear sorting, an update is available, and cancel selected. Onboarding steps are Paste a link, Pick a format, and Press Grab. Diagnostics lists its facts in plain words.

## Failure sentences

One problem has one sentence, whatever the site, VPN or sign-in setting. It names no site and ends with words that are true both under the paste field and on a row. `both` means the paste field and the failed row; a failure notification says the same as the row.

| Problem | Sentence | Shows at |
| --- | --- | --- |
| Request refused (bot check) | The site didn't accept this request. Wait a while or turn off any VPN, then try again. | both |
| YouTube check stopped or missing | This download couldn't be verified. Fix the check at the top of the window, then try again. | both |
| Private | This video is private. It needs a browser sign-in with access, then try again. | both |
| Age-restricted | This video is age-restricted. It needs a browser sign-in that can watch it, then try again. | both |
| Removed | This video is no longer available. Open it in your browser to check. | both |
| Region | This video isn't available in your region. Open it in your browser to check. | both |
| Too many requests | The site is limiting requests. Wait a while, then try again. | both |
| Refused | The site refused this request. Try again, or open the link in your browser. | both |
| No video offered | The site isn't offering a downloadable video for this link. Try again later. | both |
| No internet | No internet connection. Check it, then try again. | both |
| Sign-in unreadable | Couldn't read your browser's sign-in. Close the browser, then try again. | both |
| Downloader broken | MediaGrabber's downloader can't run. Reinstall MediaGrabber, then try again. | both |
| Media tools unusable | MediaGrabber's media tools couldn't be used. Reinstall MediaGrabber, then try again. | both |
| Unfinished file | The download didn't finish as one playable file. Try again. | row |
| File not checked | The saved file couldn't be checked. Try again. | row |
| Name too long | The file name is too long for this folder. Choose a shorter file name format, then try again. | row |
| Folder away | The download folder isn't available. Reconnect its drive, then try again. | row |
| Passcode needed | This recording needs a passcode. Choose Enter passcode. | both |
| Passcode wrong | That passcode didn't work. Choose Enter passcode to try again. | both |
| Unknown | Something went wrong for an unknown reason. Try again, or open the link in your browser. | both |
| Quality missing | The quality you picked isn't available. Grab the link again with another quality. | row |
| Disk full | The disk is full. Free some space, then try again. | row |
| Folder not writable | The download folder isn't writable. Allow writing to it, then try again. | row |
| File access | macOS refused access to a file. Try again, or open Log for the details. | row |
| Ended early | The download kept ending early. Check your connection, then try again. | row |
