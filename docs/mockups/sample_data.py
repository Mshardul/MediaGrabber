"""Sample data every screen draws from, so one download looks the same everywhere."""

from dataclasses import dataclass, replace

AREAS = (
    ("home", "Home"),
    ("playlist", "Playlist"),
    ("table", "Table"),
    ("chrome", "Chrome"),
    ("orb", "Orb"),
    ("icons", "Icons"),
    ("dialog", "Dialogs"),
    ("onboarding", "Onboarding"),
    ("preferences", "Preferences"),
    ("help", "Help"),
    ("about", "About"),
    ("column-interactions", "Column interactions"),
)

# Large areas are split into topic pages, one source folder each; the first keeps the area's file.
SUBPAGES = {
    "home": (
        ("1-grab", "Grab view"),
        ("2-checked", "After a check"),
        ("3-problems", "Problems"),
    ),
    "chrome": (
        ("1-window", "Window"),
        ("2-issues", "Issue dialogs"),
        ("3-alerts", "Alerts"),
        ("4-controls", "Buttons and popups"),
        ("5-update", "App update"),
        ("6-states", "Interaction states"),
    ),
    "preferences": (
        ("1-downloads", "Downloads"),
        ("2-appearance", "Appearance"),
        ("3-network", "Network"),
        ("4-signin", "Sign-in and cookies"),
        ("5-updates", "Updates"),
        ("7-licenses", "Licenses"),
        ("8-advanced", "Advanced"),
        ("9-diagnostics", "Diagnostics"),
    ),
    "dialog": (
        ("1-questions", "Questions"),
        ("2-removals", "Removals and stops"),
        ("3-notices", "Notices"),
    ),
    "table": (
        ("1-rows", "Rows"),
        ("2-actions", "Actions and reasons"),
        ("3-sort", "Sort and filter"),
        ("4-empty", "Empty views"),
    ),
}

THEMES = (
    (
        "aurora",
        "Aurora",
        (("mint", "Mint & Iris"), ("lime", "Lime & Forest"), ("magenta", "Magenta & Violet")),
    ),
    (
        "tapedeck",
        "Tape Deck",
        (("teal", "Teal & Rust"), ("plum", "Plum & Blush"), ("navy", "Navy & Aqua")),
    ),
)
DEFAULT_THEME, DEFAULT_PALETTE = "aurora", "mint"

STATE_LABELS = {
    "queued": "Queued",
    "probing": "Probing",
    "running": "Downloading",
    "awaitingNameChoice": "Needs a choice",
    "paused": "Paused",
    "waitingForNetwork": "Waiting for network",
    "cooldown": "Cooling down",
    "completed": "Saved",
    "cancelled": "Cancelled",
    "failed": "Failed",
}

FAILURE_SENTENCES = {
    "rateLimited": "The site is limiting requests. Wait a while, then try again.",
    "botCheck": (
        "The site didn't accept this request. Wait a while or turn off any VPN, then try again."
    ),
    "sabrGated": "The site isn't offering a downloadable video for this link. Try again later.",
    "formatsMissing": (
        "The quality you picked isn't available. Grab the link again with another quality."
    ),
    "cookieReadFailed": "Couldn't read your browser's sign-in. Close the browser, then try again.",
    "geoBlocked": "This video isn't available in your region. Open it in your browser to check.",
    "private": "This video is private. It needs a browser sign-in with access, then try again.",
    "unavailable": "This video is no longer available. Open it in your browser to check.",
    "ageRestricted": (
        "This video is age-restricted. It needs a browser sign-in "
        "that can watch it, then try again."
    ),
    "networkDown": "No internet connection. Check it, then try again.",
    "diskFull": "The disk is full. Free some space, then try again.",
    "permissionDenied": "The download folder isn't writable. Allow writing to it, then try again.",
    "incomplete": "The download kept ending early. Check your connection, then try again.",
    "depMissing": "MediaGrabber's downloader can't run. Reinstall MediaGrabber, then try again.",
    "potProviderDown": (
        "This download couldn't be verified. Fix the check "
        "at the top of the window, then try again."
    ),
    "mediaToolsUnavailable": (
        "MediaGrabber's media tools couldn't be used. Reinstall MediaGrabber, then try again."
    ),
    "unfinishedFile": "The download didn't finish as one playable file. Try again.",
    "fileCheckFailed": "The saved file couldn't be checked. Try again.",
    "nameTooLong": (
        "The file name is too long for this folder. "
        "Choose a shorter file name format, then try again."
    ),
    "destinationUnavailable": (
        "The download folder isn't available. Reconnect its drive, then try again."
    ),
    "passcodeRequired": "This recording needs a passcode. Choose Enter passcode.",
    "passcodeRejected": "That passcode didn't work. Choose Enter passcode to try again.",
    "unknown": (
        "Something went wrong for an unknown reason. Try again, or open the link in your browser."
    ),
}

FIRST_RUN_STEPS = (
    ("Paste a link", "Any video page URL."),
    ("Pick a format", "Video quality or audio only."),
    ("Press Grab", "It saves to your folder."),
)


@dataclass(frozen=True)
class Download:
    title: str
    site: str
    state: str
    kind: str = "Video"
    quality: str | None = None
    size: str | None = None
    duration: str | None = None
    added: str = "28 Nov, 09:14"
    progress: int | None = None
    speed: str | None = None
    eta: str | None = None
    remark: str = ""
    failure: str | None = None
    link: str = ""


def _failed(title, site, failure, **fields):
    return Download(
        title, site, "failed", failure=failure, remark=FAILURE_SENTENCES[failure], **fields
    )


DOWNLOADS = (
    Download(
        "How a tape deck works",
        "YouTube",
        "running",
        quality="1080p",
        size="412 MB",
        duration="18:42",
        progress=62,
        speed="6.4 MB/s",
        eta="0:24",
    ),
    Download("Northern lights over Tromsø, 4K", "Vimeo", "queued", duration="7:05", remark="#1"),
    Download("Field recording: monsoon on a tin roof", "SoundCloud", "probing", kind="Audio"),
    Download(
        "The history of the compact cassette",
        "Internet Archive",
        "paused",
        quality="720p",
        size="268 MB",
        duration="31:10",
        progress=35,
    ),
    Download(
        "Weekly design review",
        "Zoom",
        "waitingForNetwork",
        quality="720p",
        size="190 MB",
        duration="52:18",
        progress=48,
        remark="No connection",
    ),
    Download(
        "Analog synth patching for beginners",
        "YouTube",
        "cooldown",
        duration="24:51",
        remark="Try again in 1:00",
    ),
    Download(
        "Slow-baked sourdough, start to finish",
        "YouTube",
        "completed",
        quality="1080p",
        size="356 MB",
        duration="14:03",
    ),
    Download(
        "Evening raga, live session",
        "SoundCloud",
        "completed",
        kind="Audio",
        quality="m4a",
        size="11 MB",
        duration="12:27",
    ),
    Download("Timelapse of a city waking up", "Web", "cancelled", duration="3:48"),
    _failed("Restoring a 1970s receiver", "YouTube", "rateLimited"),
    _failed("Street food walk in Pune", "YouTube", "botCheck"),
    _failed("Unlisted rehearsal take", "YouTube", "sabrGated"),
    _failed("Deep sea footage in 8K", "Vimeo", "formatsMissing"),
    _failed("Members-only studio tour", "YouTube", "cookieReadFailed"),
    _failed("Regional cup final highlights", "YouTube", "geoBlocked"),
    _failed("Family reunion video", "Vimeo", "private"),
    _failed("Deleted interview", "YouTube", "unavailable"),
    _failed("Late night documentary", "YouTube", "ageRestricted"),
    _failed("Commute podcast, episode 41", "SoundCloud", "networkDown", kind="Audio"),
    _failed("Full conference keynote", "Internet Archive", "diskFull"),
    _failed("Lecture 7: signal and noise", "Web", "permissionDenied"),
    _failed("Three hour ambient mix", "SoundCloud", "incomplete", kind="Audio"),
    _failed("Pottery wheel basics", "Vimeo", "depMissing"),
    _failed("How vinyl is pressed", "YouTube", "potProviderDown"),
    _failed("Client call, 21 November", "Zoom", "passcodeRequired"),
    _failed("Onboarding session recording", "Zoom", "passcodeRejected"),
    _failed("Archive reel 12", "Web", "unknown"),
    Download(
        "Rain on the harbour, ten hours",
        "YouTube",
        "awaitingNameChoice",
        quality="1080p",
        size="1240 MB",
        duration="10:00:00",
        progress=100,
        remark="A file with this name is already here.",
    ),
    _failed("Reel-to-reel splicing basics", "YouTube", "mediaToolsUnavailable"),
    _failed("Dubbing tapes without hiss", "Vimeo", "unfinishedFile"),
    _failed("A walk through the sound archive", "Internet Archive", "fileCheckFailed"),
    _failed("Every track from the 1974 field sessions", "SoundCloud", "nameTooLong"),
    _failed("Studio tour, part two", "YouTube", "destinationUnavailable"),
)

_COOLING = replace(DOWNLOADS[5], quality="1080p", size="305 MB", progress=20)
_UNTITLED = Download("", "Web", "probing", link="https://vimeo.com/884213507")
_QUEUED_AGAIN = Download(
    "Cassette head cleaning, three ways",
    "YouTube",
    "queued",
    quality="720p",
    size="142 MB",
    progress=20,
    remark="#2",
)

# One row for each job state, plus a row with no title yet and a queued row that had started.
TABLE_ALL = (
    *DOWNLOADS[:3],
    _UNTITLED,
    *DOWNLOADS[3:5],
    _COOLING,
    _QUEUED_AGAIN,
    *DOWNLOADS[6:10],
    *(row for row in DOWNLOADS if row.state == "awaitingNameChoice"),
)
IN_PROGRESS = (
    "queued",
    "probing",
    "running",
    "paused",
    "waitingForNetwork",
    "cooldown",
    "awaitingNameChoice",
)
TABLE_DOWNLOADING = tuple(row for row in TABLE_ALL if row.state in IN_PROGRESS)
TABLE_DONE = tuple(row for row in TABLE_ALL if row.state == "completed")
TABLE_INACTIVE = tuple(row for row in DOWNLOADS if row.state in ("cancelled", "failed"))


def _megabytes(row):
    return int(row.size.split()[0])


# Rows with no known size stay last whichever way the column is sorted.
TABLE_BY_SIZE = tuple(sorted((r for r in TABLE_ALL if r.size), key=_megabytes)) + tuple(
    r for r in TABLE_ALL if not r.size
)
QUALITY_CHOICES = ("1080p", "720p", "m4a")
QUALITY_CHECKED = ("720p", "m4a")
TABLE_BY_QUALITY = tuple(row for row in TABLE_ALL if row.quality in QUALITY_CHECKED)
TITLE_QUERY = "cassette"
TABLE_BY_TITLE = tuple(row for row in TABLE_ALL if TITLE_QUERY in row.title.lower())

# View: heading, message, button.
EMPTY_VIEWS = {
    "All": ("No downloads yet", "Everything you grab is listed here.", "Grab a link"),
    "Downloading": ("Nothing is downloading", "Downloads in progress show up here.", "Grab a link"),
    "Done": ("Nothing saved yet", "Finished downloads show up here.", "Grab a link"),
    "Inactive": (
        "Nothing needs attention",
        "Failed and cancelled downloads show up here.",
        "Grab a link",
    ),
    "Notifications": (
        "No notifications",
        "Alerts are kept here until you clear them or the app closes.",
        "",
    ),
    "Filtered": (
        "No downloads match",
        "Your column filters hide every download here.",
        "Clear filters",
    ),
}

PLAYLIST_NAME = "Restoring old hi-fi, the full series"
PLAYLIST_SITE = "YouTube"
PLAYLIST_UPLOADER = "Workbench Audio"

# Title, duration, approximate size, picker note.
PLAYLIST_ITEMS = (
    ("Opening the case safely", "8:12", "94 MB", ""),
    ("Cleaning the controls", "11:47", "135 MB", "Already saved"),
    ("Replacing the belts", "15:03", "172 MB", "In queue"),
    ("Recapping the power supply", "22:36", "258 MB", ""),
    ("Aligning the tape heads", "17:20", "198 MB", ""),
    ("Final listening test", "6:55", "79 MB", ""),
)


def clock(seconds):
    hours, rest = divmod(seconds, 3600)
    minutes, seconds = divmod(rest, 60)
    head = f"{hours}:{minutes:02}" if hours else str(minutes)
    return f"{head}:{seconds:02}"


def _seconds(duration):
    total = 0
    for part in duration.split(":"):
        total = total * 60 + int(part)
    return total


def _total(megabytes):
    return f"{megabytes / 1000:.1f} GB" if megabytes >= 1000 else f"{megabytes} MB"


@dataclass(frozen=True)
class PickerRow:
    title: str
    duration: str
    size: str
    note: str = ""
    checked: bool = True


@dataclass(frozen=True)
class Picker:
    rows: tuple[PickerRow, ...]
    query: str = ""
    queued: bool = False
    files_here: bool = False

    @property
    def shown(self):
        return tuple(row for row in self.rows if self.query.lower() in row.title.lower())

    @property
    def selected(self):
        return sum(row.checked for row in self.rows)

    @property
    def subtitle(self):
        return (
            f"{PLAYLIST_NAME} · {PLAYLIST_SITE} · by {PLAYLIST_UPLOADER} · {len(self.rows)} items"
        )

    @property
    def summary(self):
        chosen = [row for row in self.rows if row.checked]
        parts = [f"{len(chosen)} of {len(self.rows)} selected"]
        if queued := sum(row.note == "In queue" for row in chosen):
            parts.append(f"{queued} already in queue")
        if chosen:
            parts.append(f"≈ {clock(sum(_seconds(row.duration) for row in chosen))}")
            parts.append(f"≈ {_total(sum(int(row.size.split()[0]) for row in chosen))}")
        if self.query:
            parts.append(f"{len(self.shown)} shown")
        return " · ".join(parts)


_FRESH = tuple(PickerRow(title, length, size) for title, length, size, _ in PLAYLIST_ITEMS)
_LONG_EXTRA = (
    (
        "Choosing replacement capacitors without losing the original sound of the deck",
        "19:44",
        "226 MB",
    ),
    ("Lubricating the transport", "9:31", "108 MB"),
    ("Fixing a noisy motor", "13:58", "160 MB"),
    ("Repairing the meter lamps", "7:26", "85 MB"),
    ("Restoring the wooden case", "24:10", "276 MB"),
    ("Setting the bias", "10:49", "124 MB"),
)
PICKER_FRESH = Picker(_FRESH)
PICKER_QUEUED = Picker(
    tuple(
        PickerRow(title, length, size, note, checked=not note or note == "In queue")
        for title, length, size, note in PLAYLIST_ITEMS
    ),
    queued=True,
)
PICKER_FILES_HERE = Picker(
    tuple(
        PickerRow(r.title, r.duration, r.size, note="File here" if index < 2 else "")
        for index, r in enumerate(_FRESH)
    ),
    files_here=True,
)
PICKER_FILTERED = Picker(_FRESH, query="ap")
PICKER_NONE = Picker(tuple(PickerRow(r.title, r.duration, r.size, checked=False) for r in _FRESH))
PICKER_LONG = Picker(_FRESH + tuple(PickerRow(*item) for item in _LONG_EXTRA))


def _child(index, state, **fields):
    title, duration, size, _ = PLAYLIST_ITEMS[index]
    if state in ("completed", "running"):
        fields = {"quality": "1080p", "size": size, **fields}
    return Download(title, PLAYLIST_SITE, state, duration=duration, **fields)


_RUNNING = {"progress": 62, "speed": "6.4 MB/s", "eta": "0:24"}
GROUP_ACTIVE = (
    _child(0, "completed"),
    _child(1, "completed"),
    _child(2, "running", **_RUNNING),
    _child(3, "queued"),
    _child(4, "queued"),
    _child(5, "queued"),
)
GROUP_MIXED = (
    _child(0, "completed"),
    _child(1, "completed"),
    _child(2, "failed", failure="botCheck"),
    _child(3, "cancelled"),
    _child(4, "running", **_RUNNING),
    _child(5, "queued"),
)

# Job states each action applies to.
CANCELLABLE = tuple(state for state in IN_PROGRESS if state != "awaitingNameChoice")
GROUP_ACTIONS = (
    ("pause", "Pause all", ("running",)),
    ("restart", "Restart failed", ("failed", "cancelled")),
    ("stop", "Cancel all", CANCELLABLE),
)


def rollup(children):
    """The header's counts, with zeros hidden."""
    counts = (
        ("done", ("completed",)),
        ("failed", ("failed",)),
        ("cancelled", ("cancelled",)),
        ("in progress", CANCELLABLE),
    )
    parts = [f"{len(children)} items"]
    for label, states in counts:
        if found := sum(child.state in states for child in children):
            parts.append(f"{found} {label}")
    return " · ".join(parts)


def group_count(children):
    """The short count a playlist row shows; the full counts are its hover text."""
    done = sum(child.state == "completed" for child in children)
    failed = sum(child.state == "failed" for child in children)
    count = f"{done} of {len(children)}"
    return f"{count} · {failed} failed" if failed else f"{count} done"


def rollup_tenths(children):
    """Overall progress, rounded to the nearest ten percent."""
    total = sum(100 if c.state == "completed" else c.progress or 0 for c in children)
    return round(total / len(children) / 10) * 10


# Video-level actions as group, icon, label and offering states; a group change draws a divider.
VIDEO_ACTIONS = (
    ("flow", "pause", "Pause", ("running",)),
    ("flow", "resume", "Resume", ("paused",)),
    ("flow", "stop", "Cancel", CANCELLABLE),
    ("recovery", "restart", "Restart", ("failed", "cancelled")),
    ("recovery", "sign-in", "Restart with sign-in", ()),
    ("recovery", "lock", "Enter passcode", ()),
    ("recovery", "question", "Choose file name", ("awaitingNameChoice",)),
    ("queue", "force-start", "Force start", ("cooldown",)),
    ("video", "reveal", "Reveal", ("completed",)),
    ("video", "open", "Open", tuple(STATE_LABELS)),
    ("video", "log", "Log", tuple(s for s in STATE_LABELS if s not in ("queued", "probing"))),
    ("remove", "trash", "Remove", tuple(STATE_LABELS)),
)
# Shown beside a greyed action in the popover caption.
ACTION_WHY = {
    "Pause": "only while downloading",
    "Resume": "only while paused",
    "Cancel": "only until it finishes",
    "Restart": "only after a failure or a cancel",
    "Restart with sign-in": "only when signing in could fix the failure",
    "Enter passcode": "only when a recording asks for one",
    "Choose file name": "only while it waits for a file name",
    "Force start": "only when it is waiting to start",
    "Reveal": "only once it is saved",
    "Log": "not before it starts",
    "Pause all": "only while something is downloading",
    "Restart failed": "only when something failed or was cancelled",
    "Cancel all": "only while something is unfinished",
}
# The selection bar keeps a fixed slot for these and shows the rest only when they apply.
BAR_ALWAYS = ("Pause", "Resume", "Cancel", "Restart", "Remove")

SIGN_IN_FAILURES = ("ageRestricted", "private", "botCheck")
PASSCODE_FAILURES = ("passcodeRequired", "passcodeRejected")
# Actions on one video only, so a selection's toolbar leaves them out.
ROW_ONLY_ACTIONS = ("Enter passcode", "Choose file name", "Reveal", "Open", "Log")


def offers(download, label, states):
    """Whether a row offers an action; sign-in restart and passcode depend on the failure."""
    if label == "Restart with sign-in":
        return download.failure in SIGN_IN_FAILURES
    if label == "Enter passcode":
        return download.failure in PASSCODE_FAILURES
    return download.state in states


def table_rail(inactive):
    return tuple(
        ("Inactive", inactive) if name == "Inactive" else (name, badge) for name, badge in HOME_RAIL
    )


# Level, text, action, when: newest first, as the Notifications pane lists them.
NOTIFICATIONS = (
    ("problem", "Couldn't save Tape hiss explained", "Restart", "Just now"),
    ("problem", "YouTube check stopped", "View", "2 min ago"),
    ("healthy", "The downloader is working again", None, "9 min ago"),
    ("healthy", "Slow-baked sourdough, start to finish saved", "Reveal", "12 min ago"),
    ("problem", "Sourdough basics: 3 of 11 videos failed", "Restart", "20 min ago"),
    ("healthy", "Restoring old hi-fi, 6 of 6 videos saved", "Reveal", "30 min ago"),
    ("warning", "3 still running; the new limit applies as they finish", None, "40 min ago"),
    ("healthy", "Report copied", None, "45 min ago"),
    ("healthy", "Your browser's sign-in can be read.", None, "46 min ago"),
    (
        "warning",
        "Couldn't read your browser's sign-in. Close the browser and try again.",
        None,
        "47 min ago",
    ),
    ("warning", "That proxy address isn't valid. The last good one is kept.", None, "48 min ago"),
    (
        "warning",
        "Pick a browser to retry Tape hiss explained with your sign-in.",
        None,
        "49 min ago",
    ),
    (
        "warning",
        "macOS is blocking MediaGrabber's notifications.",
        "Open System Settings",
        "49 min ago",
    ),
    ("problem", "Couldn't restart the YouTube check.", "View", "50 min ago"),
    ("blocked", "Disk is full", "View", "1 hour ago"),
    ("problem", "Couldn't read your download list.", "Show copy", "1 hour ago"),
    ("problem", "Couldn't read your download list.", "Show file", "2 hours ago"),
    ("problem", "Couldn't save your download list.", "Try again", "2 hours ago"),
    ("blocked", "Vimeo is paused", "View", "Yesterday"),
    (
        "healthy",
        "Slow-baked sourdough, start to finish: "
        "the complete eight-hour fermentation masterclass saved",
        "Reveal",
        "Yesterday",
    ),
)

PAGES = ("Home", "Preferences", "Help", "About")
PAGE_ICONS = {"Home": "home", "Preferences": "gear", "Help": "question", "About": "info"}
# A row without a name is the divider between adding links and filtering downloads.
_FILTERS = ("All", "Downloading", "Done")
HOME_RAIL = (
    ("Grab", 0),
    (None, 0),
    *((name, 0) for name in _FILTERS),
    ("Inactive", 2),
)
SIZES = (
    ("compact", "Compact 820"),
    ("regular", "Regular 960"),
    ("wide", "Wide 1440"),
)

# The Compact layout shows the Home rail as icons only.
RAIL_ICONS = {
    "Grab": "grab",
    "All": "rail-all",
    "Downloading": "rail-downloading",
    "Done": "rail-done",
    "Inactive": "rail-inactive",
    "Downloads": "folder",
    "Appearance": "picture",
    "Network": "connection",
    "Sign-in & cookies": "signin",
    "Updates": "restart",
    "Licenses": "log",
    "Advanced": "tools",
    "Diagnostics": "pulse",
    "Ask": "question",
    "Add links": "share",
    "Fix a problem": "tools",
    "The Product": "info",
    "The Person": "person",
}
FIRST_RAIL = (
    ("Grab", 0),
    (None, 0),
    *((name, 0) for name in _FILTERS),
    ("Inactive", 0),
)

LEVELS = {"blocked": "Blocked", "problem": "Problem", "warning": "Warning", "healthy": "Healthy"}
_SEVERITY = ("blocked", "problem", "warning", "healthy")

# The sign-in chip and rows show the same drawing as the sign-in restart.
ICON_ALIASES = {"signin": "sign-in"}

CATEGORIES = (
    ("connection", "Connection"),
    ("signin", "Sign-in"),
    ("tools", "Tools"),
    ("storage", "Storage"),
)


@dataclass(frozen=True)
class Issue:
    category: str
    level: str
    minutes_ago: int
    title: str
    detail: str
    action: str | None = None


def _issue(category, level, minutes_ago, title, detail, action=None):
    return Issue(category, level, minutes_ago, title, detail, action)


_OFFLINE = _issue(
    "connection",
    "blocked",
    1,
    "You're offline",
    "Downloads continue when you're back online.",
    "Check again",
)
_PAUSED = _issue(
    "connection",
    "blocked",
    12,
    "Vimeo is paused",
    "Vimeo keeps limiting requests. Try again later, or turn off your VPN.",
    "Retry now",
)
_COOLING = _issue(
    "connection", "warning", 1, "YouTube is cooling down", "Downloads from YouTube resume in 4:29."
)
_ONE_AT_A_TIME = _issue(
    "connection",
    "warning",
    8,
    "YouTube downloads run one at a time",
    "This helps avoid more limits.",
)
_PERMISSION = _issue(
    "signin",
    "problem",
    6,
    "MediaGrabber can't read your Safari sign-in",
    "Allow access in System Settings, then try again.",
    "Open System Settings",
)
_NO_PROFILE = _issue(
    "signin",
    "problem",
    6,
    "No Chrome profile found",
    "Choose another browser to use its sign-in.",
    "Choose browser",
)
_DAMAGED = _issue(
    "tools",
    "blocked",
    20,
    "This copy of MediaGrabber is damaged",
    "The downloader and the YouTube check are missing. Downloads can't start.",
    "Download again",
)
_CHECK_STOPPED = _issue(
    "tools",
    "problem",
    3,
    "YouTube check stopped",
    "Some YouTube downloads may fail or be lower quality.",
    "Restart",
)
_CANT_UPDATE = _issue(
    "tools",
    "warning",
    50,
    "MediaGrabber can't update itself here",
    "Move it to get the updates that keep downloads working. Your downloads stay where they are.",
    "Move to Applications",
)
_APP_UPDATE = _issue(
    "tools",
    "warning",
    30,
    "A new version is ready",
    "MediaGrabber 1.4 is ready to install.",
    "View update",
)
_RESTARTING = _issue(
    "tools",
    "warning",
    0,
    "YouTube check restarting",
    "It stopped unexpectedly and is starting again.",
)
_DISK_FULL = _issue(
    "storage",
    "blocked",
    2,
    "Disk is full",
    "Free some space so downloads can continue.",
    "Show folder",
)
_FOLDER = _issue(
    "storage",
    "blocked",
    5,
    "Can't save to Downloads",
    "The folder is missing or locked. Choose another folder.",
    "Choose folder",
)
_NOT_SAVED = _issue(
    "storage",
    "problem",
    4,
    "The download list couldn't be saved",
    "MediaGrabber couldn't write to its own data, "
    "so recent changes may be lost if it quits. Try again.",
    "Try again",
)

_UNREAD = _issue(
    "storage",
    "problem",
    6,
    "The download list isn't being saved",
    "Move the old file, then reopen MediaGrabber.",
    "Show file",
)

HEALTH_SAMPLES = {
    "unread-list": (_UNREAD,),
    "healthy": (),
    "one": (_CHECK_STOPPED,),
    "several": (
        _COOLING,
        _PAUSED,
        _ONE_AT_A_TIME,
        _PERMISSION,
        _CHECK_STOPPED,
        _DISK_FULL,
    ),
    "offline": (_OFFLINE,),
    "permission": (_PERMISSION,),
    "no-profile": (_NO_PROFILE,),
    "damaged": (_DAMAGED, _CANT_UPDATE),
    "stopped": (_CHECK_STOPPED, _APP_UPDATE),
    "restarting": (_RESTARTING, _APP_UPDATE),
    "storage": (_DISK_FULL, _FOLDER, _NOT_SAVED),
}


def sorted_issues(sample, category):
    found = [issue for issue in HEALTH_SAMPLES[sample] if issue.category == category]
    return sorted(found, key=lambda issue: (_SEVERITY.index(issue.level), issue.minutes_ago))


def worst_level(sample, category):
    issues = sorted_issues(sample, category)
    return issues[0].level if issues else "healthy"


@dataclass(frozen=True)
class DialogSpec:
    when: str
    kind: str
    title: str
    message: str
    buttons: tuple
    dont_ask: bool = False
    details: str = ""


_CANCEL = ("Cancel", "standard")
_REMOVE_MESSAGE = "You keep the files you already have."
_LOST = "You'll lose 1 new video that still needs a name."
_UNINSTALL = "The app and its list go. You keep your files."
_KEEP_CANCEL = (("Keep downloading", "standard"), ("Cancel downloads", "danger"))

# Wording and buttons follow the dialog table in the design system; the filled button is last.
DIALOGS = {
    "links": (
        DialogSpec(
            when="You add a link you already downloaded.",
            kind="info",
            title="Download again?",
            message="You've already downloaded this.",
            buttons=(_CANCEL, ("Download again", "main")),
        ),
        DialogSpec(
            when="A running download's file name is already taken.",
            kind="info",
            title="A file with this name is already here",
            message="Replace moves “Rain on the har…n hours.mp4” to the Trash.",
            buttons=(("Skip", "plain"), ("Replace", "standard"), ("Keep both", "main")),
        ),
        DialogSpec(
            when="File name taken, on a drive with no Trash.",
            kind="info",
            title="A file with this name is already here",
            message="Replace deletes “Rain on the har…n hours.mp4”.",
            buttons=(("Skip", "plain"), ("Replace", "standard"), ("Keep both", "main")),
        ),
        DialogSpec(
            when="You remove a download that still needs a name.",
            kind="error",
            title="Delete this download?",
            message="You'll lose this new video. It still needs a name.",
            buttons=(("Delete", "standard"), ("Keep", "main")),
        ),
        DialogSpec(
            when="You add a link that is still in progress.",
            kind="info",
            title="Already in your list",
            message="This link hasn't finished downloading.",
            buttons=(("Download again", "standard"), ("Cancel", "main")),
        ),
        DialogSpec(
            when="You add a link that failed or was cancelled.",
            kind="info",
            title="Try this one again?",
            message="It's in your list but didn't finish.",
            buttons=(_CANCEL, ("Restart", "main")),
        ),
    ),
    "incoming": (
        DialogSpec(
            when="A site not on your sign-in list needs sign-in.",
            kind="info",
            title="Use sign-in for this site?",
            message="MediaGrabber will use your browser sign-in for Vimeo.",
            buttons=(("Not now", "standard"), ("Use sign-in", "main")),
        ),
    ),
    "actions": (
        DialogSpec(
            when="You force start with all download slots busy.",
            kind="info",
            title="Start this now?",
            message="The oldest active download goes back to the queue.",
            buttons=(_CANCEL, ("Start now", "main")),
        ),
        DialogSpec(
            when="You drag a row while the table is sorted.",
            kind="info",
            title="Clear sorting?",
            message="Moving rows turns off sorting.",
            buttons=(_CANCEL, ("Move rows", "main")),
        ),
        DialogSpec(
            when="You open the app from outside Applications.",
            kind="info",
            title="Move MediaGrabber to Applications?",
            message="Move it to get the updates that keep downloads working.",
            buttons=(("Not now", "standard"), ("Move", "main")),
        ),
    ),
    "remove": (
        DialogSpec(
            when="You remove one download.",
            kind="error",
            title="Remove this download?",
            message=_REMOVE_MESSAGE,
            buttons=(_CANCEL, ("Remove", "danger")),
            dont_ask=True,
        ),
        DialogSpec(
            when="You remove several downloads at once.",
            kind="error",
            title="Remove 3 downloads?",
            message=_REMOVE_MESSAGE,
            buttons=(_CANCEL, ("Remove", "danger")),
        ),
        DialogSpec(
            when="You remove several, one still needing a name.",
            kind="error",
            title="Remove 3 downloads?",
            message=_LOST,
            buttons=(_CANCEL, ("Remove", "danger")),
        ),
    ),
    "cancel": (
        DialogSpec(
            when="You choose Cancel all on a playlist.",
            kind="error",
            title="Cancel this playlist?",
            message="Downloads stop. You keep the files you already have.",
            buttons=_KEEP_CANCEL,
            dont_ask=True,
        ),
        DialogSpec(
            when="You cancel several selected downloads.",
            kind="error",
            title="Cancel selected downloads?",
            message="Downloads stop. You keep the files you already have.",
            buttons=_KEEP_CANCEL,
            dont_ask=True,
        ),
    ),
    "app": (
        DialogSpec(
            when="You choose Reset settings in Preferences.",
            kind="error",
            title="Reset settings?",
            message="Preferences reset. Downloads and columns stay.",
            buttons=(_CANCEL, ("Reset", "danger")),
        ),
        DialogSpec(
            when="You quit while downloads are unfinished.",
            kind="error",
            title="Quit MediaGrabber?",
            message="Unfinished downloads stay in your list for next time.",
            buttons=(_CANCEL, ("Quit anyway", "danger")),
        ),
        DialogSpec(
            when="You quit, and the app cannot save your list.",
            kind="warning",
            title="Couldn't save before quitting",
            message="Quitting now loses your latest changes.",
            buttons=(_CANCEL, ("Quit anyway", "main")),
            details="Couldn't save your download list.",
        ),
        DialogSpec(
            when="You uninstall while three downloads are unfinished.",
            kind="error",
            title="Uninstall MediaGrabber?",
            message="3 downloads stop. You keep your files.",
            buttons=(_CANCEL, ("Uninstall", "danger")),
        ),
        DialogSpec(
            when="You uninstall with nothing unfinished.",
            kind="error",
            title="Uninstall MediaGrabber?",
            message=_UNINSTALL,
            buttons=(_CANCEL, ("Uninstall", "danger")),
        ),
        DialogSpec(
            when="You uninstall while a download needs a name.",
            kind="error",
            title="Uninstall MediaGrabber?",
            message=_LOST,
            buttons=(_CANCEL, ("Uninstall", "danger")),
        ),
    ),
    "notices": (
        DialogSpec(
            when="You open a downloaded file that is gone.",
            kind="warning",
            title="File moved",
            message="The file is no longer at that location.",
            buttons=(("OK", "main"),),
        ),
        DialogSpec(
            when="You choose Log, and the log no longer exists.",
            kind="warning",
            title="Log unavailable",
            message="This download's log is no longer available.",
            buttons=(("OK", "main"),),
        ),
        DialogSpec(
            when="Another app sends something that isn't a link.",
            kind="warning",
            title="Couldn't open that link",
            message="The link was missing or not a web address.",
            buttons=(("OK", "main"),),
        ),
        DialogSpec(
            when="Move, but Applications already has a copy.",
            kind="warning",
            title="Already in Applications",
            message="Quit this copy and open the one in Applications.",
            buttons=(("OK", "main"),),
        ),
        DialogSpec(
            when="You choose Move, and the move fails.",
            kind="warning",
            title="Couldn't move MediaGrabber",
            message="Drag it into your Applications folder.",
            buttons=(("OK", "main"),),
        ),
        DialogSpec(
            when="Uninstall can't delete the app's data.",
            kind="warning",
            title="Couldn't remove MediaGrabber",
            message="Its data couldn't be deleted, so it's still installed.",
            buttons=(("OK", "main"),),
        ),
        DialogSpec(
            when="Share bundle can't create its file.",
            kind="warning",
            title="Couldn't share the diagnostics",
            message="The file to share couldn't be created. Use Copy report instead.",
            buttons=(("OK", "main"),),
        ),
        DialogSpec(
            when="Uninstall can't move the app to the Trash.",
            kind="warning",
            title="One step left",
            message="App data is gone. Move the app to the Trash.",
            buttons=(("OK", "main"),),
        ),
    ),
}


@dataclass(frozen=True)
class OnboardingState:
    mood: str
    headline: str
    status: str
    buttons: tuple
    earlier: bool = False
    busy: bool = False


# Wording follows the onboarding tables in the design system; the first button is the main one.
ONBOARDING = {
    "testing": OnboardingState(
        "searching",
        "Welcome to MediaGrabber",
        "Checking that the app works…",
        ("Continue",),
        busy=True,
    ),
    "passed": OnboardingState("waiting", "You're all set", "MediaGrabber is ready.", ("Continue",)),
    "failed": OnboardingState(
        "clouded",
        "The check didn't pass",
        "You're offline.\nConnect to the internet and try again.",
        ("Try again", "Continue anyway"),
    ),
    "failed-other": OnboardingState(
        "clouded",
        "The check didn't pass",
        "MediaGrabber couldn't finish the check.\nTry again, or continue anyway.",
        ("Try again", "Continue anyway"),
    ),
    "damaged": OnboardingState(
        "clouded",
        "This copy is damaged",
        "Download a fresh copy from the download page.",
        ("Download again", "Check again"),
        earlier=True,
    ),
    "repair": OnboardingState(
        "clouded",
        "MediaGrabber needs repair",
        "Download a fresh copy. Your list is safe.",
        ("Download again", "Check again", "Open Home"),
        earlier=True,
    ),
    "repair-checking": OnboardingState(
        "searching",
        "MediaGrabber needs repair",
        "Checking…",
        ("Download again", "Check again", "Open Home"),
        earlier=True,
        busy=True,
    ),
}
EARLIER_VERSION = "0.9.2"

# Name, shown, fixed. The current order; Actions is pinned last and left out.
COLUMN_MENU = (
    ("Title", True, True),
    ("Thumbnail", True, False),
    ("Progress", True, False),
    ("Speed", True, False),
    ("ETA", True, False),
    ("Quality", True, False),
    ("Size", True, False),
    ("Status", False, False),
    ("Type", False, False),
    ("Site", False, False),
    ("Remark", False, False),
    ("Added at", False, False),
    ("Finished at", False, False),
    ("Duration", False, False),
    ("Destination", False, False),
    ("Attempt", False, False),
    ("Client used", False, False),
)

HELP_RAIL = (
    ("Ask", 0),
    ("Add links", 0),
    ("Fix a problem", 0),
)
# Help page: subtitle, resting orb mood, question keys.
HELP_PAGES = {
    "Ask": (
        "Pick a question and the orb answers.",
        "waiting",
        ("sites", "file", "quality", "audio", "playlist", "allowed"),
    ),
    "Add links": (
        "Four ways to give MediaGrabber a link.",
        "drag",
        ("paste", "drag", "copy", "share"),
    ),
    "Fix a problem": (
        "Choose what you’re seeing.",
        "clouded",
        ("start", "stopped", "slow", "signin", "private", "else"),
    ),
}
# Every answer: question, headline, three steps, note, button.
HELP_ANSWERS = {
    "sites": (
        "Which sites work?",
        "YouTube, and many more",
        (
            "Single videos and whole playlists",
            "Zoom recordings, with their passcode",
            "If one won’t work, the check says why",
        ),
        "The quickest test is to paste the link.",
        "Go to Grab",
    ),
    "file": (
        "Where’s my file?",
        "In the folder you saved to",
        ("Open Done in Home’s sidebar", "Open the ⋯ menu on its row", "Choose Reveal in Finder"),
        "That’s Downloads, unless you picked another.",
        "Show finished",
    ),
    "quality": (
        "Which quality?",
        "Higher is sharper and bigger",
        (
            "1080p suits most screens",
            "The size shows before you Grab",
            "Your last choice is filled in next time",
        ),
        "Preferences can fix one quality for every link.",
        "Open Preferences",
    ),
    "audio": (
        "Only the sound?",
        "Pick Audio before you Grab",
        ("Paste the link", "Change Video to Audio", "Choose M4A or MP3, then Grab"),
        "Always want audio? Set it in Preferences.",
        "Go to Grab",
    ),
    "playlist": (
        "A whole playlist?",
        "Take all of it, or pick",
        ("Paste the playlist’s link", "Press Grab all", "Untick what you don’t want, then Add"),
        "Videos you already have start unticked.",
        "Go to Grab",
    ),
    "allowed": (
        "Is this allowed?",
        "Only what you have the right to",
        (
            "Your own uploads are fine",
            "So is what the owner lets you take",
            "A site’s own rules may forbid it",
        ),
        "When in doubt, ask the owner.",
        "Go to Grab",
    ),
    "paste": (
        "Paste",
        "Paste it into the box",
        ("Copy the link in your browser", "Open Grab on Home", "Press ⌘V in the box"),
        "The box empties once you press Grab.",
        "Go to Grab",
    ),
    "drag": (
        "Drag",
        "Drag it onto the window",
        (
            "Drag the link from your browser",
            "Drop it anywhere on MediaGrabber",
            "Grab opens with it filled in",
        ),
        "This works from any page of the app.",
        "Go to Grab",
    ),
    "copy": (
        "Copy",
        "Just copy it",
        ("Copy a link anywhere", "Come back to MediaGrabber", "It’s waiting for you on Grab"),
        "Clipboard detection starts switched on.",
        "Open Preferences",
    ),
    "share": (
        "Share",
        "Send it from another app",
        (
            "Select the link there",
            "Open the Share or Services menu",
            "Choose the MediaGrabber entry",
        ),
        "Share needs turning on once in System Settings.",
        "Go to Grab",
    ),
    "start": (
        "It won’t start",
        "Look at the top of the window",
        (
            "A check there will be outlined",
            "Click it to see what’s wrong",
            "Press the button it offers",
        ),
        "Nothing outlined? Run a health check.",
        "Open Diagnostics",
    ),
    "stopped": (
        "It stopped halfway",
        "Its row tells you why",
        (
            "Waiting for network: it carries on",
            "Cooling down: it tries again",
            "Failed: read why, then Restart",
        ),
        "Cancelled downloads can be restarted too.",
        "Show downloads",
    ),
    "slow": (
        "It’s very slow",
        "Something is holding it back",
        (
            "Check Limit download speed is Off",
            "Try with your VPN switched off",
            "Give a busy site some time",
        ),
        "Fewer run at once if a site pushes back.",
        "Open Network",
    ),
    "signin": (
        "It wants a sign-in",
        "Lend it your browser’s sign-in",
        (
            "Choose your signed-in browser",
            "Safari also needs Full Disk Access",
            "Choose Restart with sign-in on it",
        ),
        "Your sign-in goes only to that site.",
        "Choose a browser",
    ),
    "private": (
        "Private or unavailable",
        "Some videos are closed off",
        (
            "Check it plays in your browser",
            "Private: choose that browser here",
            "Removed or blocked: it can’t be saved",
        ),
        "Retrying won’t bring back a removed video.",
        "Choose a browser",
    ),
    "else": (
        "Something else",
        "Send us the details",
        ("Press Run check in Diagnostics", "Press Copy report", "Press Report a problem and paste"),
        "The report never includes your sign-in.",
        "Open Diagnostics",
    ),
}

# Rail groups for Preferences: caption, then the panes under it.
PREFS_RAIL = (
    ("General", ("Downloads", "Appearance")),
    ("Network & sign-in", ("Network", "Sign-in & cookies")),
    ("System", ("Updates", "Licenses", "Advanced", "Diagnostics")),
)
PALETTES = (
    (
        "aurora",
        (("mint", "Mint & Iris"), ("lime", "Lime & Forest"), ("magenta", "Magenta & Violet")),
    ),
    ("tapedeck", (("teal", "Teal & Rust"), ("plum", "Plum & Blush"), ("navy", "Navy & Aqua"))),
)
LICENSES = (
    ("MediaGrabber", "MIT-licensed; each tool keeps its own license"),
    ("yt-dlp", "Unlicense"),
    ("FFmpeg", "LGPL 2.1 or later"),
    ("LAME", "LGPL 2.1 or later"),
    ("Node", "MIT"),
    ("YouTube check helper", "GPL 3.0 only"),
    ("Sparkle", "MIT"),
)
# Label, value, verdict (ok, warn or bad); example values for the mockup.
DIAGNOSTIC_ROWS = (
    ("Last check", "Passed, 2 minutes ago", "ok"),
    ("Downloader", "Working", "ok"),
    ("Media tools", "Working", "ok"),
    ("YouTube check", "Running", "ok"),
    ("Browser sign-in", "Safari, readable", "ok"),
    ("Connection", "Online", "ok"),
    ("Slowdowns", "None", "ok"),
)
DIAGNOSTIC_ICONS = {
    "Downloader": "rail-downloading",
    "Media tools": "tools",
    "YouTube check": "search",
    "Browser sign-in": "sign-in",
    "Connection": "connection",
    "Slowdowns": "state-cooldown",
}
DIAGNOSTIC_TECHNICAL = (
    ("Helper port", "127.0.0.1:8421"),
    ("Client order", "web, ios, tv"),
    ("Detected client", "web"),
)
# The Privacy statement opened from About: promise, then sections of ("p", text) and ("ul", items)
PRIVACY_PROMISE = (
    "Your data stays on your Mac. MediaGrabber has no account, no analytics and no telemetry."
)
PRIVACY_SECTIONS = (
    (
        "What goes over the internet",
        (
            (
                "ul",
                (
                    "<b>The sites you download from.</b> The app fetches the video or sound you "
                    "asked for, "
                    "straight from the site.",
                    "<b>Link lookups.</b> When you paste a link, or the app picks one up from "
                    "your clipboard, "
                    "it asks that site for the title and the available formats.",
                    "<b>A setup check.</b> The first-run check, and Run check in Diagnostics, "
                    "play a short "
                    "public sample video to confirm downloading works.",
                    "<b>Update checks.</b> If automatic updates are on, the app looks for a newer "
                    "version of "
                    "itself about once a day. A new version downloads only after you accept it. "
                    "Turn this off in Preferences → Updates.",
                    "<b>Two small daily refreshes.</b> One is a list that lets the app keep "
                    "working when a "
                    "site changes, and it cannot be turned off. The other checks for an updated "
                    "version of "
                    "the small helper that runs on your Mac.",
                ),
            ),
            (
                "p",
                "Each service involved can see your network address, as with any web request. "
                "Nothing else is sent anywhere.",
            ),
        ),
    ),
    (
        "Your sign-in",
        (
            (
                "p",
                "Using a browser's sign-in is optional, and the app never asks for it up front. "
                "If you choose a browser, the app reads its sign-in on your Mac and passes it to "
                "the site "
                "you are downloading from, the way your browser would. It stores only which "
                "browser you "
                "chose, never sends sign-in details anywhere else, and never writes them to its "
                "logs.",
            ),
        ),
    ),
    (
        "Your clipboard",
        (
            (
                "p",
                "With clipboard detection on, the app looks at text you copy for a web link. "
                "It does not keep that text.",
            ),
        ),
    ),
    (
        "What is saved on your Mac",
        (
            (
                "ul",
                (
                    "Your preferences.",
                    "Your download list and history: links, titles and folders.",
                    "Logs. They hold video links and titles, the warnings and errors a download "
                    "produced, "
                    "and the destination folder. Sign-in contents and proxy passwords are never "
                    "written, "
                    "and your home folder is shortened to a tilde.",
                ),
            ),
        ),
    ),
    (
        "Sharing a report",
        (
            (
                "p",
                "A diagnostic bundle is made only when you press Share bundle. It holds the end "
                "of the log, "
                "the log of your latest download and the Diagnostics report, and goes only where "
                "you send it. "
                "It includes links and titles, so share it only with people you trust.",
            ),
        ),
    ),
)

BUTTON_SIZES = (("large", "44 main action"), ("standard", "34 standard"), ("compact", "28 compact"))

QUALITY_ROWS = (
    ("2160p", ""),
    ("1440p", ""),
    ("1080p", ""),
    ("720p", ""),
    ("480p", ""),
    ("Best available", ""),
)

LANGUAGE_ROWS = tuple(
    (name, "Original" if name == "English" else "")
    for name in (
        "Arabic",
        "Bengali",
        "Dutch",
        "English",
        "French",
        "German",
        "Gujarati",
        "Hindi",
        "Indonesian",
        "Italian",
        "Japanese",
        "Korean",
        "Marathi",
        "Polish",
        "Portuguese",
        "Spanish",
        "Tamil",
        "Turkish",
        "Ukrainian",
        "Vietnamese",
    )
)

# Mood: heading, message, actions.
ORB_MESSAGES = {
    "waiting": ("Whatever you need", "Paste a link above and MediaGrabber fetches it for you.", ()),
    "resting": (*EMPTY_VIEWS["Downloading"][:2], (EMPTY_VIEWS["Downloading"][2],)),
    "clouded": (*EMPTY_VIEWS["Filtered"][:2], (EMPTY_VIEWS["Filtered"][2],)),
    "searching": ("Looking for it…", "Checking your link.", ()),
    "drag": ("Drop it in", "Let go and MediaGrabber checks the link.", ()),
}

TYPE_ROWS = (("Video", ""), ("Audio", ""))
AUDIO_FORMAT_ROWS = (("M4A", ""), ("MP3", ""))
FOLDER_ROWS = (("Downloads", "~/Downloads"), ("Talks", "~/Movies/Talks"), ("Choose…", ""))


@dataclass(frozen=True)
class Choice:
    kind: str
    format: str
    language: str
    folder: str


VIDEO_CHOICE = Choice("Video", "1080p", "English", "Downloads")
AUDIO_CHOICE = Choice("Audio", "M4A", "English", "Downloads")


@dataclass(frozen=True)
class Result:
    title: str
    file: str = ""
    length: str = ""
    size: str = ""
    picture: bool = True
    exists: bool = False


VIDEO_LINK = "https://www.youtube.com/watch?v=a8Fh2kQz9Lm"
VIDEO_RESULT = Result("How a tape deck works", "How a tape deck works.mp4", "18:42", "412 MB")
EXISTING_RESULT = Result(
    "How a tape deck works", "How a tape deck works.mp4", "18:42", "412 MB", exists=True
)
AUDIO_RESULT = Result("How a tape deck works", "How a tape deck works.m4a", "18:42", "17 MB")
PLAYLIST_LINK = "https://www.youtube.com/playlist?list=PL9h3kq2"


def playlist_result(count):
    return Result(f'"{PLAYLIST_NAME}" · {count} items', picture=False)


ZOOM_LINK = "https://zoom.us/rec/share/Wq3v8kT1"

LINK_HINT = "You can also drag a link in."

# About and Developer
ABOUT_RAIL = (("The Product", 0), ("The Person", 0))
APP_VERSION = "1.0.0"
APP_PROMISE = "Paste a link. Keep the video, or just the sound."
APP_ABOUT = (
    "A talk for the flight. A song for the run. A playlist for the weekend. "
    "Keeping them shouldn't need a browser extension or a website full of ads. "
    "MediaGrabber is a Mac app that turns a link into a file, video or just the sound. "
    "Free and open source, under the MIT license.",
    "MediaGrabber keeps your data on your Mac. There is no account, no analytics and no telemetry, "
    "and the app's logs stay on your computer unless you share them. "
    "Your download list and history are stored in the app's own folders, where you can find them.",
)
PRODUCT_LINKS = (
    ("What’s new", "info"),
    ("Licenses", "log"),
    ("Privacy", "lock"),
    ("Project page", "github"),
    ("Report a problem", "mail"),
)
UPDATE_VERSION = "1.4"


@dataclass(frozen=True)
class UpdateState:
    title: str
    message: str
    icon: str


# The icon is a table status, or "restart" for an update that is ready.
UPDATE_STATES = {
    "checking": UpdateState("Checking for updates", "Looking for a newer version.", "probing"),
    "current": UpdateState(
        "You're up to date", f"MediaGrabber {APP_VERSION} is the latest version.", "completed"
    ),
    "found": UpdateState(
        f"MediaGrabber {UPDATE_VERSION} is ready",
        f"You have {APP_VERSION}. The update is 38 MB.",
        "restart",
    ),
    "busy": UpdateState(
        f"MediaGrabber {UPDATE_VERSION} is ready",
        "Unfinished downloads stay in your list for next time.",
        "restart",
    ),
    "downloading": UpdateState(f"Downloading {UPDATE_VERSION}", "21 MB of 38 MB.", "running"),
    "installing": UpdateState(
        f"Installing {UPDATE_VERSION}", "MediaGrabber will relaunch in a moment.", "cooldown"
    ),
    "failed": UpdateState("Couldn't update", "Check your connection, then try again.", "failed"),
}

DEVELOPER_NAME = "Shardul Lingwal"
# The only text that differs by theme: theme, headline, "About me" paragraphs
DEVELOPER_VOICES = (
    (
        "aurora",
        "Distributed systems by profession. Useful tools by choice.",
        (
            "My work has spanned marketing platforms, payments and AI video checks, taking me from "
            "building features to leading teams. Today I’m a backend engineering lead with 7+ "
            "years’ experience. I hold an M.Tech from IIIT Bangalore and I’m pursuing an Executive "
            "MBA at IIM Kashipur.",
            "Alongside work, I build web and Mac projects, including MediaGrabber. "
            "Chess and sudoku "
            "give me something to think through, while badminton gets me moving. I "
            "enjoy mountains, "
            "travel and scooter rides. When I slow down, I read across genres, including poetry.",
        ),
    ),
    (
        "tapedeck",
        "Backend by trade, tinkerer by habit.",
        (
            "Hi there, Shardul here! I’m a backend engineering lead with 7+ years of professional "
            "experience. I’ve built some software and led a few teams along the way. I’ve got an "
            "M.Tech from IIIT Bangalore, and I’m back in student mode for an Executive MBA at IIM "
            "Kashipur.",
            "A good weekend? A scooter ride, perhaps some mountains, and a book. Add chess, sudoku "
            "or badminton, and I’m set. Travel and poetry are always welcome. I also build web and "
            "Mac projects, MediaGrabber included. "
            "If something here sounds like you, come say hello.",
        ),
    ),
)
# Name and icon
DEVELOPER_LINKS = (
    ("GitHub", "github"),
    ("LinkedIn", "linkedin"),
    ("Portfolio", "portfolio"),
    ("Email", "mail"),
)
