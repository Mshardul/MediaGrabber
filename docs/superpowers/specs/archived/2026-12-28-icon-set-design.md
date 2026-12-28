# Icon set

The app shows its own drawn icons, one drawing per theme, wherever it shows a symbol, glyph or state mark today.

Ticket: mg-010.

## Intent

The icon sets are drawn and locked, but most wait outside the app, which still shows system symbols, text glyphs and colour dots. Bringing all of them in first means each later screen builds from ready icons and needs no second visual pass.

## Goals

- Every locked drawing is bundled and has a name the app can use.
- Every place that shows a symbol, text glyph or status dot today shows its drawing, except those listed under Kept as they are.
- Preferences rows have their 30pt icon tile, and the sidebar rails show icons beside their labels.
- Icon sizes come from one ladder of named steps.

## Non-goals

- Drawing "what's new", which no screen shows.
- Building places the app lacks: title bar icons, health chip icons, dialog cards and their header marks, the row's video or audio mark, the thumbnail placeholder picture, and button or picker lead icons. Their screen tickets use the names added here.

## Anti-goals

- A system symbol standing in for a drawing that exists.
- A colour written into a drawing or at a call site.

## Sources of truth

The drawings are the SVG files. Colour and use follow [design-system.md](../../design-system.md) §3.4. Which drawing a place takes follows the mockups (`docs/mockups/src` and `RAIL_ICONS` in `sample_data.py`). Icon sizes are the ones in `docs/mockups/tokens.css`.

## Approaches

- **Bring in every set and fill the places that exist.** One ticket closes, and the rows waiting on it are free. Some drawings are bundled before a screen shows them.
- **Also build the missing places.** Icons arrive complete, but this pulls in the title bar, health chips, dialogs and table cell work of other tickets.
- **Each screen ticket brings its own icons.** Nothing unused is ever bundled, but the icon ticket stays open and blocks the rest.

Chosen: the first.

## Design

### Files and names

The files in `docs/mockups/icons-pending/` move into `Resources/Icons/<theme>/`, each with a `DrawnIconName` case. The pending folder and the code in `docs/mockups/build.py` that reads it go.

### Colour

Drawings follow the palette by role, with these variants: danger for remove, failed and destructive confirmation; warning and each health level in its severity colour; table header icons in the header text colour; a tick in a checkbox in the box's text colour.

### Places

| Today | Drawing |
| --- | --- |
| Sort up and down, filter, columns menu, disclosure | the table control set |
| Ticks, close, menu ticks | check, close |
| Playlist picker and table checkboxes (`☑ ☐` text in the table) | a themed box with the check drawing |
| Destructive confirmation triangle | dialog error |
| Warning, success and alert symbols | level warning, healthy, problem |
| Share tip | share |
| Drag-link hint's hand symbol | the chain link with a pointer |
| Unsorted column arrow | the unsorted wedges; mg-017 removes it with the sort button |
| Stepper `−` and `+` text | the minus and plus drawings |
| Health chip `↻` | restart |
| Developer page `GH` | GitHub |
| Status dot in the table title cell | the state icon; a running row keeps its spinner |
| Home, Preferences and About sidebar rows | the drawing named for each in `RAIL_ICONS`; Logs takes log and Privacy takes lock |
| Preferences rows | a 30pt tile with the drawing the mockups give that row |

Every icon beside a label is hidden from VoiceOver, and every icon-only control keeps its spoken label and hover name.

### Sizes

`Icon` takes a named step instead of a number: extra small 11, check 12, field 13, standard 15, mark 16, Grab 18, dialog head 19. Each place takes the step the mockups use for it.

### Kept as they are

- The `≈` in sizes is text.
- Health chip dots stay until mg-210 and mg-244, which settle the levels and the chips.

## Testing

- Every name has a file in both themes, no file is left over, and each parses.
- Every `IconKind` resolves to a drawing in both themes, and the app draws no system symbol.
- Every job state and every Preferences pane maps to an icon.
- Each size step has its value.
- `make screenshots` in both themes, compared with the mockups.

## Left to the builder

The case names, how the table renders drawn icons and the checkbox in AppKit, and where the Preferences row tile gets its icon.
