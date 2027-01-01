# Job status, rail, and actions

This document describes the final look of the app for job status, Home rail filters, and row / playlist-group actions — not the current codebase and not a changelog.

**Status:** locked 2026-09-12.  
**Owner:** Phase 11 (Home manager chrome).  
**As-shipped engine transitions (today’s code):** `state-flow.md`.

## 1. The ten states

`JobState`: `queued` · `probing` · `running` · `paused` · `waitingForNetwork` · `cooldown(until:)` · `awaitingNameChoice` · `completed` · `cancelled` · `failed(ErrorClass)`

Row UI shows these **1:1** (plain-language aliases only). No invented display statuses (`retrying`, host-`cooling down` on a `.queued` job, etc.). Extra detail → **Remark**.

| Engine               | Row label           |
| -------------------- | ------------------- |
| `queued`             | Queued              |
| `probing`            | Probing             |
| `running`            | Downloading         |
| `paused`             | Paused              |
| `waitingForNetwork`  | Waiting for network |
| `cooldown`           | Cooling down        |
| `awaitingNameChoice` | Needs a choice      |
| `completed`          | Saved               |
| `cancelled`          | Cancelled           |
| `failed`             | Failed              |

**Status column:** kept in Columns menu; **hidden by default** (rail is the everyday filter; column is optional). Labels stay 1:1 with the table above — never free text.

## 2. Rail (filters only — not statuses)

| Rail | Includes |
| --- | --- |
| **Downloading** | probing, running, queued, paused, waitingForNetwork, cooldown, awaitingNameChoice |
| **Done** | completed |
| **Inactive** | failed, cancelled |
| **All** | everything |

Badge on **Inactive** = count of failed + cancelled.

A download that fails also raises an alert with **Restart** that opens the Notifications pane (design-system §4.4), and a macOS notification while the app is in the background; the row keeps its own reason.

## 3. State diagram (single-video job)

```mermaid
stateDiagram-v2
    direction TB

    [*] --> queued : Grab / Restart

    queued --> probing : scheduler\n(needs metadata)
    queued --> running : scheduler\nor Force start
    queued --> cancelled : Cancel

    probing --> queued : probe ok
    probing --> failed : probe failed
    probing --> waitingForNetwork : offline
    probing --> cancelled : Cancel

    running --> completed : verified and\npublished
    running --> awaitingNameChoice : name taken,\nno answer yet
    awaitingNameChoice --> completed : Replace or\nnew name
    awaitingNameChoice --> cancelled : Skip
    running --> failed : give up /\nbudget exhausted
    running --> queued : auto-retry\n(backoff / host block)
    running --> cooldown : auto-retry\n(host cooldown seat)
    running --> paused : Pause
    running --> waitingForNetwork : offline
    running --> cancelled : Cancel
    running --> queued : Force-start\neviction

    paused --> queued : Resume
    paused --> cancelled : Cancel

    waitingForNetwork --> queued : online again
    waitingForNetwork --> cancelled : Cancel

    cooldown --> queued : timer elapsed
    cooldown --> running : Force start
    cooldown --> cancelled : Cancel

    failed --> queued : Restart
    cancelled --> queued : Restart

    completed --> [*] : Remove
    cancelled --> [*] : Remove
    awaitingNameChoice --> [*] : Remove
    failed --> [*] : Remove
```

### Notes

- **Cancel** = abandon → `cancelled` (terminal). Same meaning from every non-terminal state that offers it. A download that Needs a choice is complete, so it does not offer it. Wire Cancel on `cooldown` and `waitingForNetwork` (today: advertised, no-op).
- **Cancel on cooldown (Option A):** job → `cancelled`; clear that job’s deferral only. **Host `RateState` unchanged** — siblings stay gated until the host clock expires.
- **Remove** = delete the job entry from persistence (queue/history projection) plus working files and job log — not “cancel then keep in history.”
- **Restart** from `failed` / `cancelled` → `queued` with **`attempt = 0`**. The sign-in variant is offered only when no browser is chosen and a sign-in can fix the failure (age-restricted, private, YouTube bot-check). **Not Resume.** No Restart on Saved.
- **Saved** means the file was verified and delivered. A file moved or deleted later leaves the job Saved.
- **Needs a choice:** the file is downloaded and verified and waits for Skip, Replace or Keep both. It holds no download slot and never downloads again. Skip → `cancelled`. It offers no Cancel, and batch cancels leave it alone. Remove always asks, since the download is not yet in the folder.
- **Finishing:** from the start of post-processing until delivery, `running` offers no Pause, and a lost network or Force start leaves the job alone.
- **Resume** only from `paused`.
- **Force start** from `queued` when not immediately schedulable, or from `cooldown` (not from `waitingForNetwork`). Eviction → oldest running job back to `queued`; **no Remark** on victim or forced job for that event. Confirm when eviction will happen (§6).
- Auto-retry landing in `queued` (deferred) vs `cooldown` is an engine detail; row status stays honest. Backoff / host clock → Remark.
- **`depMissing`:** keep `queueHalt` (nothing schedules); onboarding and the Tools health chip report it, with no dialog. Do **not** mass-flip jobs to `paused`. Product copy may say the queue is paused.

## 3b. Playlist group (second diagram)

UI already has expand/collapse (`isCollapsed` + disclosure caret). The playlist row shows rollup + group actions. Show the group when any child matches the selected rail.

Group actions **compose** the single-job verbs — they do not invent new `JobState`s.

```mermaid
stateDiagram-v2
    direction LR

    state "Playlist group (UI)" as G {
        [*] --> expanded
        expanded --> collapsed : Collapse
        collapsed --> expanded : Expand
    }

    note right of G
      Pause all → Pause on each .running child
      Restart failed → Restart on each .failed and .cancelled child (attempt = 0)
      Cancel all → Cancel on each cancellable child:
        queued, paused, probing, running,
        cooldown, waitingForNetwork
      (confirm before Cancel all)
    end note
```

| Group action | Applies to children in | Effect |
| --- | --- | --- |
| **Pause all** | `running` only | each → `paused` |
| **Restart failed** | `failed` + `cancelled` | each → `queued`, `attempt = 0` |
| **Cancel all** | queued, paused, probing, running, cooldown, waitingForNetwork | each → `cancelled` (confirm first) |
| **Collapse / Expand** | playlist row only | hide/show children; playlist row + rollup remain |

## 4. Actions per state (single job)

Each video row's three-dot menu lists every video-level action; those not offered in the current state are disabled. A playlist row's menu does the same for the group-level actions. In the table below, ✓ means enabled.

| State | Pause | Resume | Cancel | Force start | Restart | Restart with sign-in | Enter passcode | Choose file name | Reveal | Remove | Open | Log |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `queued` | — | — | ✓ | when blocked | — | — | — | — | — | ✓ | ✓ | — |
| `probing` | — | — | ✓ | — | — | — | — | — | — | ✓ | ✓ | — |
| `running` | ✓ | — | ✓ | — | — | — | — | — | — | ✓ | ✓ | ✓ |
| `paused` | — | ✓ | ✓ | — | — | — | — | — | — | ✓ | ✓ | ✓ |
| `waitingForNetwork` | — | — | ✓ | — | — | — | — | — | — | ✓ | ✓ | ✓ |
| `cooldown` | — | — | ✓ | ✓ | — | — | — | — | — | ✓ | ✓ | ✓ |
| `awaitingNameChoice` | — | — | — | — | — | — | — | ✓ | — | ✓ | ✓ | ✓ |
| `completed` | — | — | — | — | — | — | — | — | ✓ | ✓ | ✓ | ✓ |
| `cancelled` | — | — | — | — | ✓ | — | — | — | — | ✓ | ✓ | ✓ |
| `failed` | — | — | — | — | ✓ | when offered | when needed | — | — | ✓ | ✓ | ✓ |

### Locked semantics

| Decision | Rule |
| --- | --- |
| **Remove** | Deletes the entry from the engine’s job list and persistence (`queue.json` / `history.json` projections), its working files, and the job log. The finished download stays. |
| **Cancel** | Keeps an entry in history as `cancelled`. Distinct from Remove. On cooldown: Option A (host rate unchanged). |
| **Restart** | Always fresh (`attempt = 0`). From `failed` and `cancelled` only. **No Restart on Saved.** |
| **Log** | Offered on `cooldown` and `waitingForNetwork`. Logging must be proper for user inspection and later debugging. |
| **Force start on `queued`** | Only when not immediately schedulable (deferred / host-blocked). Always on `cooldown`. |
| **UI strings** | **Force start**; **Restart**; **Restart with sign-in** (cookie / browser-sign-in path); **Enter passcode** (a recording that needs one). |

### Deliberate changes vs today

| Change | Why |
| --- | --- |
| Drop **Pause** on `queued` | Today it’s a no-op; don’t advertise it |
| **Cancel** works on `cooldown` / `waitingForNetwork` | Abandon; stop lying |
| **Restart** on `cancelled` | Same Inactive bucket as failed |
| UI verb **Restart** (engine may still be `retry`) | Matches “no Resume from Inactive” |
| No invented status strings | Remark carries why / when |
| Force start conditional on `queued` | Honesty — not “jump the line” when already next |
| **Restart failed** group action includes cancelled | Same Inactive idea |
| **Cancel all** includes cooldown + waitingForNetwork | Matches per-row Cancel once wired |

## 5. Remark catalog (keep short)

Status = plain label only. Remark = short detail; **empty** when nothing useful. Never invents a second status.

| State | Remark |
| --- | --- |
| `queued` (normal) | `#N` if behind others; else empty |
| `queued` (deferred / host-blocked) | Short wait reason, e.g. `Host cooling down` / `Try again in 1:00` / `Rate-limited` |
| `probing` | empty |
| `running` | empty (Progress / Speed / ETA) |
| `paused` | empty |
| `waitingForNetwork` | `No connection` |
| `cooldown` | `Try again in 1:00` (countdown OK) |
| `awaitingNameChoice` | `A file with this name is already here.` |
| `completed` | empty |
| `cancelled` | empty |
| `failed` | Failure sentence only (no `Failed —` prefix) |

No Remark for Force-start eviction (victim or forced job).

Remark surfaces via hover + keyboard focus; optional Columns-menu column; a11y not hover-only.

## 6. Confirmations

| Action | Confirm? |
| --- | --- |
| **Cancel all** (playlist / batch) | Yes |
| **Cancel** (single) | No |
| **Remove** | Yes when non-terminal, or when Saved with file present (optional suppress for one row; several rows always ask, and a download that Needs a choice always asks) |
| **Force start** (no eviction) | No |
| **Force start** (will evict) | Yes — _Start this now? The oldest download in progress will go back to the queue._ Confirm **Start now** |
| **Restart** / **Restart with sign-in** | No |
| **Quit** | Yes when `hasActiveJobs` or `queueHalt` (existing) |
| **depMissing** | No dialog; onboarding and the Tools health chip report it |

## 7. Active jobs (`hasActiveJobs` / quit)

`isActive` stays: **`probing`, `running`, `waitingForNetwork`, `cooldown`**.  
Not active: queued, paused, completed, cancelled, failed.

Used for quit prompt and in-flight motif — **not** the same set as the Downloading rail.

## 8. Phase 12 multi-select (same verbs)

Batch actions use the **same** verbs and eligibility as single-row / playlist group. Apply only to selected rows that offer that action.

**Chrome (locked 2026-09-22):** when ≥1 row is selected, the Columns-button row above the Downloads table shows `N selected` plus Pause, Resume, Cancel, Restart and Remove in fixed slots, each enabled when any selected row offers it and greyed otherwise. Force start and Restart with sign-in take a slot only while a selected row offers them. Reveal, Open, Log and Enter passcode act on one video, so a selection does not show them; these hide when selection is empty. Table rows do not move. Not a floating footer. Per-row Actions stay visible; selection actions are additive — a row action still targets only that row. Header select-all covers **currently visible rows only** (after rail + column filters); collapsed-away playlist children are not selected (locked 2026-09-22). On rail or column-filter change: **keep selected IDs that remain visible, drop the rest** — batch never applies to off-screen selection (locked 2026-09-22). Input: checkboxes + ⌘-click toggle + Shift-click range over visible-row order (locked 2026-09-22).

| Batch | Eligibility |
| --- | --- |
| Pause | `running` |
| Resume | `paused` |
| Cancel | cancellable states (incl. cooldown, waitingForNetwork) |
| Restart | `failed` + `cancelled` |
| Restart with sign-in | selected failed rows that offer it |
| Remove | selected (same Remove confirm policy) |
| Force start | **only when exactly one selected row is eligible** |

## 9. Rail × state (quick check)

```text
Downloading ── probing, running, queued, paused, waitingForNetwork, cooldown, awaitingNameChoice
Done ────────── completed
Inactive ────── failed, cancelled
All ─────────── ∪
```

Phase 11 shipped this contract; keep `state-flow.md` as the as-shipped transition encyclopedia until any remaining engine gaps catch up.
