# Downloads table refresh — design

Date: 29 December 2026. Plan: `docs/superpowers/plans/2026-12-29-table-refresh.md`. Ticket: mg-351.

A progress update, a status change or a selection change redraws only what changed, and the views stay in place so buttons can be pressed.

## Rule

What a cell draws and what decides that it must redraw are the same value. No list of fields is kept by hand.

## Cell content

A presenter turns a row or a playlist header, one column, the selection and the current time into a `CellContent` value. It uses no AppKit. It switches over every column without a default case, so a new column does not compile until it is presented.

A cell draws from its `CellContent` and the theme, and from nothing else. It remembers both. Showing the same pair again does nothing; showing a different one updates the same view. Creating a cell and updating a cell are the same call.

A playlist header's content holds only what the header draws. A progress bar's content holds the job state as well as the fraction, so a stopped row can be drawn differently from a running one.

## Updating the table

`RowStore` has a revision number that rises on every change it takes in, progress included. SwiftUI passes it to the grid, which is how the grid learns that something changed.

On an update the grid inserts, removes and moves rows by row id, then shows fresh content in every cell that exists. Rows that are not on screen cost nothing until they are scrolled to. A change of columns or theme reloads the table.

Selection, headers, column widths and keyboard chrome are re-applied only when their own input has changed, never just because progress arrived. Dates are formatted by one shared formatter.

The countdown timer and column auto-fit use the same presenter.

## Refresh rate and order

The engine keeps the latest progress of each running job and publishes it at most twice a second. Status changes and added or removed downloads are published at once.

| Sort | When rows re-order | Columns |
| --- | --- | --- |
| Live | As soon as a value changes | Title, Status, Type, Quality, Size, Site, Added at, Finished at, Duration, Destination, Attempt, Client used |
| Every 3 seconds | On every sixth progress update | Progress, ETA |
| None | Never | Speed, Remark, Actions, checkbox |

Clicking a header sorts at once, and adding or removing a download or changing its state re-orders at once. Between re-orders rows keep their places, even when a value or a playlist total is recalculated. Playlists follow the same rules. A saved sort on a column that no longer sorts shows the normal newest-first order.

Under Progress or ETA a row can still move as the pointer reaches it, at most once every 3 seconds apart from the events above. No rule tracks the pointer. Speed swings too much to order by, and Remark holds sentences and countdowns that have no useful order.

## Identity

Buttons, the checkbox and the disclosure arrow send the row or playlist id. Nothing keeps a row position. Keyboard focus is kept by row id, so an inserted row does not move it to another download.

## Approaches

Re-applying every visible cell while cells still read from several places was the smaller change; cells would stay dependent on row position and hard to test. SwiftUI `Table` would rewrite pinned columns, headers, filters and row dragging, and the fault is in the data flow rather than in AppKit. `NSTableViewDiffableDataSource` could replace the insert, remove and move code; its behaviour with row dragging is unproven and the current code works.

## Tests

The presenter is tested as plain values. Grid tests check that: the checkbox follows the selection; the disclosure arrow collapses its own playlist after a row is inserted above; the Client column updates while a job runs; a speed change leaves a playlist header's views alone; row and button views survive progress; keyboard focus stays on its row when another is inserted; a progress tick does not re-apply the selection.

Engine tests check that several progress lines inside half a second publish one update with the latest value, and that a state change is not held back. Row store tests check that a Progress or ETA sort keeps its order for five updates and re-orders on the sixth, that a state change re-orders at once, and that a saved Speed or Remark sort shows the normal order.
