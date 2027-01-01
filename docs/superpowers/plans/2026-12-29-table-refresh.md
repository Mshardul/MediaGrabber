# Downloads Table Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The downloads table redraws only what changed, keeps its views, and can never show a stale cell or act on the wrong row. Progress arrives at most twice a second, and a sorted table holds still between re-orders.

**Architecture:** A pure presenter produces one `Equatable` value per cell. Each cell view remembers the value it shows. The controller matches rows by id and pushes fresh values into existing cells.

**Tech Stack:** Swift 6, macOS 14, AppKit `NSTableView` inside SwiftUI, XCTest.

**Spec:** [2026-12-29-table-refresh-design.md](../specs/2026-12-29-table-refresh-design.md). Ticket: mg-351.

## Global Constraints

- Read [AGENTS.md](../../../AGENTS.md) and [coding-standards.md](../../coding-standards.md) first. Comments are one line, say why, and name no ticket or spec section.
- Build and test with `make` only. Each task ends with `make fix` and the tests it names. Run the whole `make test` once, in the last task.
- No git commands. No new dependency, suppression or lint setting change.
- Never change a test to make it pass.
- The working tree already holds an uncommitted first pass at this ticket (`DownloadsGridController+Sync.swift`, `RowPaint.swift`, `DownloadsGridProgressTests.swift`). Build on it.
- After adding or removing files, run `mise exec -- tuist generate --no-open`.
- Markdown prose is one paragraph per line.

## Review Focus

1. A cell reused after a theme change, with unchanged text: it takes the new colours (Task 2).
2. A row inserted above the focused or clicked row: focus and clicks stay with their own download (Task 3).
3. A playlist collapsed while its child is downloading: no stale child cells, header still updates (Task 3).
4. A row that becomes hidden by the current rail or filter: removed, neighbours keep their views (Task 3).
5. A countdown row scrolled off and back: shows the current seconds (Task 3).

---

### Task 1: Cell content and presenter

**Files:**

- Create: `Sources/App/Table/CellContent.swift`
- Create: `Sources/App/Table/GridCellPresenter.swift`
- Modify: `Sources/App/Table/TablePresentation.swift` (`dataColumnText` and `metadataColumnText` switch over every `ColumnID`; `dateString` uses one shared `DateFormatter`)
- Test: `Tests/AppUnitTests/GridCellPresenterTests.swift`

**Interfaces:**

- Produces:

```swift
enum GridColumn: Equatable { case selection, data(ColumnID) }

enum CellContent: Equatable {
    case empty
    case text(String, toolTip: String?)
    case title(title: String, state: JobState, thumbnailURL: String?, showThumbnail: Bool, detail: String)
    case status(text: String, state: JobState, remark: String)
    case progress(fraction: Double?, state: JobState)
    case actions(jobID: UUID, available: Set<RowAction>)
    case checkbox(jobID: UUID, selected: Bool)
    case disclosure(groupID: UUID, title: String, collapsed: Bool)
    case groupTitle(title: String, total: Int, done: Int, rollup: Double)
    case groupActions(groupID: UUID, canPause: Bool, canRestart: Bool, canCancel: Bool)
}

struct PresentationContext { var selectedJobIDs: Set<UUID>; var showThumbnail: Bool; var now: Date }

@MainActor enum GridCellPresenter {
    static func content(for item: VisibleItem, column: GridColumn, context: PresentationContext) -> CellContent
}
```

- [ ] **Step 1: Write the failing tests**

`test_checkboxFollowsSelection`: content for a child's `.selection` column is `.checkbox(jobID:, selected: true)` only when its id is in `selectedJobIDs`.

`test_clientColumnShowsThePlayerClient`: `.data(.clientUsed)` for a snapshot with `playerClientUsed: "tv_simply"` is `.text("tv_simply", toolTip: nil)`.

`test_groupTitleIgnoresSpeedAndEta`: two `PlaylistGroup` values differing only in `speedBytesPerSec` and `etaSeconds` give equal content for every column.

`test_stoppedAndRunningProgressDiffer`: a paused and a running row with the same fraction give different `.progress` content.

`test_countdownRemarkUsesContextTime`: two contexts five seconds apart give different `.status` content for a cooling-down row.

- [ ] **Step 2:** `mise exec -- tuist generate --no-open`, then `make test ONLY=MediaGrabberTests/GridCellPresenterTests`. Expected: FAIL (types missing).
- [ ] **Step 3:** Implement the two files. Reuse `TablePresentation` for every string and fraction. No `default:` over `ColumnID`.
- [ ] **Step 4:** `make fix`, then the same test. Expected: PASS.

---

### Task 2: Cells draw only their content

**Files:**

- Create: `Sources/App/Table/GridCell.swift`
- Modify: `Sources/App/Table/DownloadsGridCellViews.swift`, `GridTitleCellView.swift`, `GridStatusCellView.swift`, `GridLabelField.swift`
- Modify: `Sources/App/Table/DownloadsGridCells.swift`, `Sources/App/Theme/Palette.swift` (`PaletteTokens: Equatable`)
- Test: `Tests/AppUnitTests/GridCellTests.swift`

**Interfaces:**

- Consumes: `CellContent`, `GridCellPresenter`
- Produces:

```swift
enum GridIntent: Equatable {
    case row(UUID, RowAction)
    case group(UUID, PlaylistGroupAction)
    case toggleSelection(UUID)
    case setCollapsed(UUID, Bool)
}

struct CellAppearance: Equatable { let kind: ThemeKind; let palette: PaletteTokens }

@MainActor protocol GridCell: NSView {
    var shown: (content: CellContent, appearance: CellAppearance)? { get set }
    var send: ((GridIntent) -> Void)? { get set }
    func draw(_ content: CellContent, tokens: DownloadsGridTokens)
}

extension GridCell {
    func show(_ content: CellContent, appearance: CellAppearance, tokens: DownloadsGridTokens)
}
```

`show` returns without drawing when both values equal `shown`.

- [ ] **Step 1: Write the failing tests**

`test_showingTheSameContentTwiceDoesNotRedraw`: a test `GridCell` counting `draw` calls sees one.

`test_newAppearanceRedrawsUnchangedContent`: same content, different `CellAppearance`, two calls.

`test_actionButtonSendsItsJobID`: after `show(.actions(jobID: id, available: [.pause]), …)`, clicking Pause sends `.row(id, .pause)`.

`test_disclosureSendsItsGroupID`: clicking the disclosure sends `.setCollapsed(groupID, true)`.

- [ ] **Step 2:** `make test ONLY=MediaGrabberTests/GridCellTests`. Expected: FAIL.
- [ ] **Step 3:** Conform every cell. Replace each `apply(...)` with `draw`. The disclosure and checkbox take their id from content; delete the `tag` row index and `toggleGroupCollapsed(_:)`. `tableView(_:viewFor:row:)` makes the cell for the content's case and calls `show`.
- [ ] **Step 4:** `make fix`, then the same test. Expected: PASS.

---

### Task 3: Update by id

**Files:**

- Modify: `Sources/App/Rows/RowStore.swift`, `Sources/App/Rows/RowModel.swift`
- Modify: `Sources/App/Table/DownloadsGridController.swift`, `DownloadsGridController+Sync.swift`, `+Columns.swift`, `+Countdown.swift`, `+Keyboard.swift`, `+FailureReason.swift`, `DownloadsGridView.swift`, `DownloadsTable.swift`
- Delete: `Sources/App/Table/RowPaint.swift`
- Test: `Tests/AppUnitTests/DownloadsGridProgressTests.swift`, `Tests/AppUnitTests/RowStoreTests.swift`

**Interfaces:**

- Consumes: `show`, `GridCellPresenter`
- Produces: `RowStore.revision: UInt64` (`private(set)`); `DownloadsGridController.refreshVisibleCells()`; `keyboardFocusID: VisibleItem.ID?` replacing `keyboardFocusRow`; `RowModel.patch` returns nothing

- [ ] **Step 1: Write the failing tests**

`test_revisionRisesOnProgressWithoutRecompute`: a progress event that crosses no bucket raises `revision`.

Add to `DownloadsGridProgressTests`: `test_checkboxTickFollowsSelection`, `test_collapseAfterInsertAboveHitsTheSamePlaylist`, `test_clientColumnUpdatesWhileRunning`, `test_speedChangeKeepsPlaylistHeaderViews`, `test_keyboardFocusStaysWithItsRowAfterInsert`. Add `test_progressTickDoesNotReapplySelection` (a selection-change observer counts nothing). Each asserts the drawn cell, and the header test also asserts `===` on the header's cell views.

- [ ] **Step 2:** `make test ONLY=MediaGrabberTests/DownloadsGridProgressTests` and `ONLY=MediaGrabberTests/RowStoreTests`. Expected: FAIL.
- [ ] **Step 3:** Keep `applyMembership`. Call `applySelectionHighlight`, `refreshHeaderCells`, `applyResolvedWidths` and `refreshKeyboardChrome` only when the selection, headers, widths or focus they read have changed. After it, `refreshVisibleCells` walks `enumerateAvailableRowViews` and calls `show` on each cell. Delete `rememberPaint`, `rowNeedsPaint`, `reloadRow`, `refreshLiveCells`, both `refresh…LiveCells`, `progressDisplayMark` and `liveDisplayTick`; the view takes `revision: store.revision`. The countdown timer calls `refreshVisibleCells`. Reload the table when columns or `CellAppearance` change.
- [ ] **Step 4:** `mise exec -- tuist generate --no-open`, `make fix`, both suites. Expected: PASS.

---

### Task 4: Publish progress at most twice a second

**Files:**

- Modify: `Sources/GrabberKit/Download/DownloadEngine.swift`, `DownloadEngine+Mutations.swift`, `DownloadEngine+State.swift`
- Test: `Tests/GrabberKitTests/DownloadEngineTests.swift`

**Interfaces:**

- Consumes: `EngineDependencies.clock`
- Produces: `recordProgress` stores the latest value and `emitProgress` publishes all pending values together, at most once every 500 ms. A job that leaves `running` is dropped from the pending values.

- [ ] **Step 1: Write the failing tests** with the fake clock: `test_progressLinesWithinHalfASecondPublishOnce` (latest value wins), `test_stateChangeIsNotHeldBack`, `test_finishedJobSendsNoLateProgress`.
- [ ] **Step 2:** Run the suite. Expected: FAIL.
- [ ] **Step 3:** Implement. Tests that expect one event per progress line change only by advancing the clock.
- [ ] **Step 4:** `make fix`, then the suite. Expected: PASS.

---

### Task 5: Sort sets and re-order rate

**Files:**

- Modify: `Sources/GrabberKit/Model/ColumnConfig.swift`, `Sources/App/Table/ColumnMetrics.swift`, `DownloadsGridController+Headers.swift`, `Sources/App/Rows/RowStore.swift`, `RowStore+Groups.swift`
- Test: `Tests/AppUnitTests/RowStoreTests.swift`, `RowStoreGroupTests.swift`

**Interfaces:**

- Produces: `ColumnID.supportsSort: Bool` (false for `.speed`, `.remark`, `.actions`, `.thumbnail`), replacing `ColumnMetrics.supportsSort`; a stored sort on such a column counts as no sort. For `.progress` and `.eta`, `RowStore` re-orders on every sixth progress update and otherwise keeps the current order.

- [ ] **Step 1: Write the failing tests**: `test_progressSortHoldsOrderForFiveUpdates`, `test_progressSortReordersOnTheSixth`, `test_stateChangeReordersAtOnce`, `test_speedAndRemarkHeadersDoNotSort`, `test_savedSpeedSortShowsNewestFirst`, `test_playlistsKeepTheirPlaceBetweenReorders`. `test_progressSortActive_progressEventReorders` changes with the rule: it now expects the new order on the sixth update.
- [ ] **Step 2:** Run both suites. Expected: FAIL.
- [ ] **Step 3:** Implement the spec's Refresh rate and order section.
- [ ] **Step 4:** Update the event flow in `docs/architecture.md` for the publish rate and re-order rule.
- [ ] **Step 5:** `make fix`, the suites, then `make test`. Expected: PASS. Report every failure and skipped step.
