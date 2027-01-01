# Look foundation

One definition for each part of the app's look, so a change to it is made in one or two places and every screen follows.

Tickets: mg-306, mg-004, mg-211, mg-304, mg-302, mg-338.

## Intent

Screens say what a thing is (a main button, a section heading, failure text). Only the theme and the shared controls say how it looks. Both themes and all six palettes then stay correct without per-screen work, and later screen tickets build from ready parts.

| Part of the look                       | Defined in             |
| -------------------------------------- | ---------------------- |
| Colours                                | palette tokens         |
| Family, size, weight, tracking, case   | type roles             |
| Button styles, heights, widths         | the button style       |
| Hover, press, keyboard focus, disabled | the interaction pieces |
| Icons and their sizes                  | the `Icon` view        |

## Goals

- Each row of the table above has one definition, and every screen and the downloads table read it.
- Every text colour reaches 4.5:1 on every surface of all six palettes.
- Buttons, type and interaction states match the design system and mockups in both themes.
- `make check` fails on a look written by hand outside `Sources/App/Theme` and `Sources/App/Controls`.

## Non-goals

- New icon drawings. System symbols move behind `Icon` here; the drawn icons replace them there later.
- Screen layout, dialog cards, the icon-only rail and reduced-motion work beyond what interaction states need.

## Anti-goals

- A second way to style the same thing, such as a helper that returns a bare font or colour for a screen to assemble.
- An allow-list or suppression that lets a screen keep a hand-written look.

## Sources of truth

Behaviour and values come from [design-system.md](../../design-system.md): type §3.2, buttons §3.5, interaction states §3.8, tokens §5. Values it does not give come from `docs/mockups/tokens.css` and the stylesheets under `docs/mockups/css/`, and are then written into the design system, so the two agree.

## Approaches

**Buttons and interaction states**

- A shared `ButtonStyle` configured by style, height and width, on the standard `Button`. The system reports presses, and a new screen needs no new button type.
- The three existing button views with size settings added. Smaller change, but three places define a button.
- One new button view with every setting. One place, but it wraps `Button` and has to forward what `ButtonStyle` gets for free.

Chosen: the shared `ButtonStyle`.

**Text styling**

- Named roles holding everything about a text style, applied with one call and read by SwiftUI and AppKit.
- A font-returning function per role. Tracking and case are then repeated at each call.
- A text view per role. Does not serve fields, buttons or the AppKit table.

Chosen: named roles.

**Keeping it that way**

- A check rule that fails on a hand-written look.
- Private font helpers plus review. Raw colours, system fonts and button styling still get through.
- Review alone.

Chosen: the check rule.

## Design

### Colours

`PaletteTokens` holds the token list of design system §5.1, with the values of §5.2 and §5.3 (Aurora and Tape Deck). This adds the destructive fill and its label colour and the logo ring start, and makes Tape Deck's filled button follow each palette's `--go`. Text, thin lines and icons use `accentInk` and `dangerInk`; `accent` and `danger` are fills. The logo's fixed gradient and every other literal colour live in the theme, and the table's AppKit colours are derived from the same tokens.

A test covers each text token on each surface of each palette.

### Type roles

One enum lists the roles: hero, onboarding headline, page title, section heading, brand, dialog title, large button, button, body, strong body, small, strong small, field, kicker, table header, data and badge. Each role resolves, per theme, to family, size, weight, tracking, case and line spacing.

A view applies a role with one modifier. The AppKit table asks the same role for its `NSFont` and attributes, replacing its own font list. Colour stays a separate choice from the palette, except where a role always has one (kicker, table header). Table titles use the primary text colour.

The family-and-size helpers on `Theme` become internal to the theme.

### Buttons

A `ButtonStyle` takes:

- style: main, standard, destructive or text;
- height: large (44), standard (34) or compact (28);
- width: wide (184), compact (144), hugging the label, or filling a shared row. Icon-only buttons are square.

It replaces `SkinnedPrimaryButton`, `SkinnedRowButton` and `SkinnedTextButton`, and every plain button that styles itself. Screens choose the values from context, following §3.5. The heights and widths are named constants beside the style, and pickers, segments, fields and steppers read the same heights.

### Interaction states

One modifier holds the hover, press, focus and disabled looks of §3.8 for each theme. It takes the kind of surface, because controls, list rows, links and checkboxes answer differently. The button style uses it, as do chips, fields, segments, pickers, toggles, steppers and menu rows. A control that is not a `Button` gets the same states through the modifier, not through its own gesture handling.

Chips, list rows and menu rows that are buttons get their styles in `Sources/App/Controls`, so no screen sets a button style itself. Downloads table rows are AppKit and take their tints from the same values.

Focus shows for the keyboard only. Reduce Motion removes the transitions.

### Icons

Every system symbol becomes an `IconKind` case drawn by `Icon`, which owns the size steps. The table's header images look up the same cases. Replacing a symbol with a drawing then changes only the icon layer.

### Rail count cap

One formatter returns the count, or `99+` from 100. The rail badge uses it, and it is shared so other badges can.

### Check rule

SwiftLint custom rules in `.swiftlint.yml`, excluded for `Sources/App/Theme` and `Sources/App/Controls`, fail on:

- a font set by hand (`.font(`, `Font.`, `NSFont(` and the system font factories);
- a literal colour (`Color(` with components or hex, named `Color` values, `NSColor(` likewise);
- button styling (`.buttonStyle(`, `.borderedProminent` and similar).

`Color.clear` is allowed. The messages name the thing to use instead. A script test feeds each rule a bad line and a good one. These are the only lint setting changes this design makes.

## Testing

- Palette contrast and token values for all six palettes.
- Each type role resolves to its family, size, weight and tracking in both themes.
- Button style: height and width for each setting.
- Count formatter at 0, 99 and 100.
- Script test for the check rules.
- `make screenshots` in both themes, compared with the mockups; hover, press and focus are checked by hand.

## Order

Colours, then type roles and icons, then the button style, then interaction states, then the check rule. The check rule goes last because it passes only once every screen has moved. The count cap is independent.

## Left to the builder

The names of the types and files, how the modifier detects keyboard focus on macOS 14, and how AppKit attributes are built from a role.
