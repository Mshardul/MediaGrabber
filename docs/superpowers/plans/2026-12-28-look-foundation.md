# Look Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking. Tick a task's boxes when the user accepts it.

**Goal:** Each part of the app's look (colour, type, button, interaction state, icon) has one definition, and the check run fails on a look written by hand.

**Architecture:** `Sources/App/Theme` holds palette tokens, type roles and icons; `Sources/App/Controls` holds button styles and interaction states. Screens name what a thing is through one modifier each. SwiftLint custom rules keep it so.

**Tech Stack:** SwiftUI and AppKit, Swift 6, macOS 14, XCTest, SwiftLint custom rules, Python unittest for the check tests.

**Spec:** [2026-12-28-look-foundation-design.md](../specs/2026-12-28-look-foundation-design.md). Tickets: mg-306, mg-004, mg-010 (symbol routing only, the ticket stays open), mg-211, mg-304, mg-302, mg-338.

## Global Constraints

- Read [AGENTS.md](../../../AGENTS.md) and [coding-standards.md](../../coding-standards.md) first. Comments are one line, say why, and name no ticket or spec section.
- Build and test with `make` only. Each task ends with `make fix`, then the `make test ONLY=…` it names; both pass. Run the whole `make test` once, in the last task.
- No git commands.
- No new dependency. No new suppression. The only lint setting change is Task 7's custom rules.
- Never change a test to make it pass.
- macOS deployment target 14.0.
- Other sessions edit this repository. Re-read a file before changing it; find code by symbol, not line number.
- Markdown prose is one paragraph per line.

## Review Focus

1. Changing theme or palette while the app is open: the AppKit table repaints its fonts and colours (Task 2).
2. A button label wider than its fixed width in Tape Deck's faces: it is not truncated (Task 4).
3. Keyboard only: Space and Return press every button, the focus ring shows; a mouse click shows no ring (Task 5).
4. A disabled control: no hover, press or focus look, and its label stays readable (Task 5).
5. A check rule that silently does not run where CI lints: the rule tests fail there (Task 7).

## Before Task 1

- [x] Set mg-306, mg-004, mg-211, mg-304, mg-302 and mg-338 to `in progress` in `tickets.md`, with Updated today.

---

### Task 1: Palette tokens

**Files:**

- Modify: `Sources/App/Theme/Palette.swift` (split the palette values into `Palettes.swift` if it passes the file length limit)
- Create: `Sources/App/Theme/NSColor+Palette.swift`
- Modify: `Sources/App/Table/DownloadsGridTokens.swift`, `GridTitleCellView.swift`, `ColumnWidthReadoutView.swift`, `Sources/App/Chrome/WarningBanner.swift`, and every view that uses `palette.accent` or `palette.danger` for text, icons or thin lines
- Modify: `docs/design-system.md` §5.2
- Test: `Tests/AppUnitTests/ThemeTests.swift`

**Interfaces:**

- Produces: `PaletteTokens.dangerFill`, `.onDanger`, `.ringA`, `.bannerShade: Color`; `NSColor.init(_ color: Color)`; `DownloadsGridTokens.accentInk`, `.dangerInk: NSColor`.

Values come from `docs/mockups/tokens.css`. Where design system §5.2 differs (bar fill of Plum and Navy: `#875457`, `#266C69`), use `tokens.css` and correct §5.2. Aurora: `dangerFill` = danger, `onDanger` = onAccent, `ringA` = accent. Tape Deck: `dangerFill` = dangerInk, `onDanger` = `#FFFFFF`, `ringA` = the old per-palette amber, `goFillStart` = `goFillEnd` = the new `--go`, `dim` = `faint`. `bannerShade` is black at 0.16.

- [x] **Step 1: Write the failing tests**

```swift
func test_textTokensReach4Dot5OnEverySurface() // text, dim, faint, accentInk, dangerInk, warn on ground, panelSolid, panel (over ground), all six palettes: ratio >= 4.5
func test_filledButtonLabelsReach4Dot5()       // onAccent on goFillStart and goFillEnd, onDanger on dangerFill, all six: ratio >= 4.5
func test_tapeDeckFilledButtonFollowsThePalette() // goFillStart == #DE7126, #E98C89, #2FA69A; ringA == #E4A11B, #E8B24A, #F2B12E
func test_tapeDeckTextTokens()                 // dim == faint == #6E604B, #6A6068, #5B6269; warn == #915402, #885914, #7F5B1A
```

Extend the existing faint contrast test into the first, reusing `relativeLuminance` and `contrastRatio`.

- [x] **Step 2:** `make test ONLY=AppUnitTests/ThemeTests`. Expected: FAIL (missing members).
- [x] **Step 3:** Add the tokens and values.
- [x] **Step 4:** Move the colour conversion into `NSColor+Palette.swift`. Delete `DownloadsGridTokens.hex`; make `DownloadsGridTokens.aurora` equal `make(theme: Theme(.aurora))`. The title cell's logo gradient reads `MotifView.stops`.
- [x] **Step 5:** Text, icons and thin lines use `accentInk` and `dangerInk` (find with `grep -rnE "palette\.(accent|danger)\b|tokens\.(accent|danger)\b" Sources/App`); fills keep `accent` and `danger`. `statusTextColor(.failed)` returns `dangerInk`. The banner shade reads `bannerShade`.
- [x] **Step 6:** `make fix`, then `make test ONLY=AppUnitTests/ThemeTests`. Expected: PASS. A pair still under 4.5 means the mockup value is wrong: stop and tell the user.

---

### Task 2: Type roles

**Files:**

- Create: `Sources/App/Theme/TypeRole.swift`, `TypeStyle.swift`, `View+TextRole.swift`
- Modify: `Sources/App/Theme/Theme.swift`, `Sources/App/Table/DownloadsGridTokens.swift`, `ColumnMetrics.swift`, every view calling `bodyFont`, `monoFont`, `displayFont` or `.font(`
- Modify: `docs/design-system.md` §3.2
- Test: `Tests/AppUnitTests/TypeRoleTests.swift`

**Interfaces:**

- Produces:

```swift
enum TypeRole: CaseIterable { case hero, onboardingHeadline, pageTitle, sectionHeading, brand, dialogTitle, largeButton, button, body, bodyStrong, small, smallStrong, field, kicker, tableHeader, data, badge }
struct TypeStyle: Equatable { let family: String; let size: CGFloat; let weight: Font.Weight; let tracking: CGFloat; let uppercase: Bool; let lineSpacing: CGFloat }
extension Theme { func style(_ role: TypeRole) -> TypeStyle; func font(_ role: TypeRole) -> Font; func nsFont(_ role: TypeRole) -> NSFont }
extension View { func textRole(_ role: TypeRole) -> some View }
```

Faces: display, body or mono family of the theme. "D" is display weight (Aurora semibold, Tape Deck heavy); "S" is strong weight (Aurora semibold, Tape Deck bold).

| Role | Face | Size | Weight | Tracking (em) | Line height | Replaces today's |
| --- | --- | --- | --- | --- | --- | --- |
| hero | display | 32 | D | −0.03 | 1.04 | display 32 |
| onboardingHeadline | display | 26 | D | 0 | 1.05 | display 30 |
| pageTitle | display | 20 | D | 0 | 1.2 | display 20 on pages and panes |
| sectionHeading | display | 18 | D | 0 | 1.3 | display 22; display 20 in sheets and the picker |
| brand | display | 16 | D | 0 | — | display 17 and 18 wordmark |
| dialogTitle | display | 15 | D | 0 | — | display 15; system `.headline` |
| largeButton | display | 14 | D | 0 | — | 44pt button labels |
| button | body | 12 | semibold | 0 | — | other button labels; display 12 link labels |
| body | body | 13 | regular | 0 | 1.6 | body 13 and 14 regular |
| bodyStrong | body | 13 | S | 0 | 1.6 | body 13 medium/semibold, 14 medium, 15 semibold |
| small | body | 12 | regular | 0 | 1.5 | body 10.5, 11, 11.5, 12 regular |
| smallStrong | body | 12 | S | 0 | 1.5 | body 11 and 12 medium/semibold |
| field | mono | 13 | regular | 0 | — | mono 13 |
| kicker | mono | 11 | regular | 0.16 | — | uppercase mono 11 |
| tableHeader | mono | 10 | regular | 0.08 | — | uppercase mono 10 |
| data | mono | 11 | regular | 0 | — | mono 11 and 12 |
| badge | mono | 10 | semibold | 0 | — | mono 10 semibold |

`kicker` and `tableHeader` are uppercase. `TypeStyle.tracking` is in points (em × size). `textRole` sets font, tracking, case and line spacing, and no colour.

- [x] **Step 1: Write the failing tests**

```swift
func test_rolesResolveFamilySizeAndTracking() // aurora hero: "Sora", 32, .semibold, -0.96; tapeDeck hero: "Bricolage Grotesque", .heavy
func test_tableHeaderIsUppercaseAndTracked()  // uppercase true, tracking 0.8, family = theme.monoFamily
func test_everyRoleResolvesABundledFace()     // for both themes, nsFont(role).familyName == style(role).family
func test_gridTokensFollowAThemeChange()      // make(theme: aurora).header.familyName "JetBrains Mono"; make(theme: tapeDeck) "DM Mono"
```

- [x] **Step 2:** `make test ONLY=AppUnitTests/TypeRoleTests`. Expected: FAIL (no `TypeRole`).
- [x] **Step 3:** Implement the types. Move `GridFont` into `Theme/` behind `nsFont(_:)`; the grid tokens and `ColumnMetrics` autofit ask for roles.
- [x] **Step 4:** Replace every by-hand font in views with `.textRole`, using the last column. `PrefTextField.font: Font` becomes `role: TypeRole`. Table titles use the `text` colour.
- [x] **Step 5:** Write the table into design system §3.2.
- [x] **Step 6:** `make fix`, then `make test ONLY=AppUnitTests`. Expected: PASS. Then `grep -rnE "bodyFont|monoFont|displayFont" Sources/App --include='*.swift'` lists only files in `Theme/`.
- [x] **Step 7:** `make screenshots` in both themes; the table and pages have no clipped or wrapped text that fitted before.

---

### Task 3: All symbols through `Icon`

**Files:**

- Modify: `Sources/App/Theme/Icon.swift`, `Sources/App/Theme/Icons/IconKind+Drawn.swift`
- Create: `Sources/App/Theme/IconKind+Symbol.swift` (moved from `DownloadsGridTokens.swift`)
- Modify: every file listed by `grep -rnE "systemName:|systemSymbolName|systemImage:" Sources/App`
- Test: `Tests/AppUnitTests/IconSymbolTests.swift`

**Interfaces:**

- Produces: `IconKind` gains `CaseIterable` and the cases `check`, `close`, `dragLink`, `shareExtension`, `checkboxOn`, `checkboxOff`, `success`, `alert`, `disclosureOpen`, `disclosureClosed`; `IconKind.nsImage(pointSize: CGFloat) -> NSImage?`.

Symbols: `checkmark`, `xmark`, `hand.draw`, `puzzlepiece.extension`, `checkmark.square.fill`, `square`, `checkmark.circle.fill`, `exclamationmark`, `chevron.down`, `chevron.right`, in case order. Each call site passes the size it draws today as `Icon(kind, size:)`; accessibility labels stay as they are.

- [x] **Step 1: Write the failing test**

```swift
func test_everyIconHasASymbolOrADrawing() // for IconKind.allCases, both themes: drawnName resolves, or nsImage(pointSize: 12) != nil
```

- [x] **Step 2:** `make test ONLY=AppUnitTests/IconSymbolTests`. Expected: FAIL.
- [x] **Step 3:** Add the cases and replace each call site, including `Label(…, systemImage:)` and the table header and group cells.
- [x] **Step 4:** `make fix`, then `make test ONLY=AppUnitTests`. Expected: PASS. The grep above lists only files in `Theme/`.

---

### Task 4: One button style

**Files:**

- Modify: `Sources/App/Controls/ControlSize.swift`
- Create: `Sources/App/Controls/AppButtonStyle.swift`, `View+AppButton.swift`
- Delete: `SkinnedPrimaryButton.swift`, `SkinnedRowButton.swift`, `SkinnedTextButton.swift`
- Modify: their callers, `PlaylistPickerView.swift` (drop `PlaylistPickerButtonStyle`), `ConfirmationDialog.swift`, and every screen button drawn as a button by hand
- Test: `Tests/AppUnitTests/AppButtonStyleTests.swift`

**Interfaces:**

- Consumes: `TypeRole.largeButton`, `.button`; `palette.dangerFill`, `.onDanger`, `.accentInk`.
- Produces:

```swift
enum ControlSize { static let largeHeight: CGFloat = 44; static let standardHeight: CGFloat = 34; static let compactHeight: CGFloat = 28; static let wideWidth: CGFloat = 184; static let compactWidth: CGFloat = 144 }
enum ButtonLook { case main, standard, destructive, text }
enum ButtonHeight { case large, standard, compact; var points: CGFloat }
enum ButtonWidth { case wide, compact, hug, fill, square; func points(height: ButtonHeight) -> CGFloat? }
struct AppButtonStyle: ButtonStyle
extension View { func appButton(_ look: ButtonLook, height: ButtonHeight = .standard, width: ButtonWidth = .wide) -> some View }
```

Looks: main = go fill with `onAccent`; standard = `panel` with a `stroke` border and `text`; destructive = `dangerFill` with `onDanger`; text = no box, `accentInk`, always hugs. Disabled is 45% opacity. Width by context: pages, forms, Preferences rows, picker footers and empty views wide; dialogs, popups, alerts, toolbars and Grab compact; About and Developer link buttons hug.

- [x] **Step 1: Write the failing tests**

```swift
func test_heights()  // large 44, standard 34, compact 28
func test_widths()   // wide 184, compact 144, hug nil, fill nil, square == height
func test_longestCompactLabelFits() // each compact button title, measured in theme.nsFont(.button) plus 2*Spacing.s2, is <= 144 in both themes
```

- [x] **Step 2:** `make test ONLY=AppUnitTests/AppButtonStyleTests`. Expected: FAIL.
- [x] **Step 3:** Implement the style and modifier. Pickers, segments, fields and steppers read `ControlSize`.
- [x] **Step 4:** Move every button to `.appButton` and delete the three old files and the picker's private style. A title that fails the fit test is reworded with the user's agreement, never given a new width.
- [x] **Step 5:** `make fix`, then `make test ONLY=AppUnitTests`. Expected: PASS.
- [x] **Step 6:** `make screenshots` in both themes against the mockups.

---

### Task 5: Interaction states

**Files:**

- Create: `Sources/App/Controls/InteractionLook.swift`, `View+Interactive.swift`, `View+ChipButton.swift`, `View+RowButton.swift`
- Modify: `AppButtonStyle.swift`, `SkinnedSegment.swift`, `SkinnedPicker.swift`, `SkinnedToggle.swift`, `SkinnedStepper.swift`, `PrefTextField.swift`, `Sources/App/Table/GridRowView.swift`, and every remaining `.buttonStyle(` outside `Controls/`
- Test: `Tests/AppUnitTests/InteractionLookTests.swift`

**Interfaces:**

- Consumes: `ControlSize`, `AppButtonStyle`.
- Produces:

```swift
enum InteractionSurface { case control, listRow, link, checkbox }
struct InteractionState: Equatable { var hovered = false; var pressed = false; var focused = false; var enabled = true }
struct InteractionLook: Equatable { var edge: Bool; var glowRadius: CGFloat; var innerEdge: Bool; var lift: CGFloat; var hardShadow: CGFloat; var washOpacity: Double; var ringWidth: CGFloat; var ringOffset: CGFloat; var underline: Bool; var opacity: Double
    static func resolve(_ theme: ThemeKind, _ surface: InteractionSurface, _ state: InteractionState) -> InteractionLook }
extension View { func interactive(_ surface: InteractionSurface, cornerRadius: CGFloat, isPressed: Bool = false) -> some View
    func chipButton() -> some View; func rowButton(selected: Bool) -> some View }
```

Values: control hover — Aurora edge and glow 16; Tape Deck lift 1, hard shadow 3. Control press — moves nothing; Aurora inner edge and glow 12; Tape Deck inner edge, no shadow. List row — wash 0.06 hover, 0.12 press, nothing else. Link — underline; keeps the ring. Checkbox — ring only. Ring 2pt, offset 2 Aurora (`accent2`, glow 14) and 3 Tape Deck (`text`); rows use an inset ring. Disabled — opacity 0.45 and everything else zero. Reduce Motion removes transitions. Text buttons also underline on hover.

- [x] **Step 1: Write the failing tests**

```swift
func test_hoverDiffersByTheme()          // aurora control: edge, glow 16, lift 0; tapeDeck: lift 1, hardShadow 3, glow 0
func test_pressedMovesNothing()          // lift == 0 both themes
func test_listRowTints()                 // wash 0.06 hover, 0.12 pressed, no edge, lift or glow
func test_focusRing()                    // ringWidth 2; ringOffset aurora 2, tapeDeck 3
func test_disabledShowsNoState()         // hovered+pressed+focused+disabled: opacity 0.45, ringWidth 0, lift 0, glow 0, wash 0
func test_checkboxHasNoHover()           // hovered checkbox equals the resting look
```

- [x] **Step 2:** `make test ONLY=AppUnitTests/InteractionLookTests`. Expected: FAIL.
- [x] **Step 3:** Implement the look and modifier. Remove each control's own `hovering`, `pressing` and `DragGesture`; pointer hover goes through `onPointerHover`, so screenshot runs stay still.
- [x] **Step 4:** Move chips, rail rows, menu rows and other plain buttons to `chipButton`, `rowButton` or `appButton`. AppKit table rows take their tints from `InteractionLook.washOpacity`.
- [x] **Step 5:** `make fix`, then `make test ONLY=AppUnitTests`. Expected: PASS.
- [x] **Step 6:** `make`, then check by hand in both themes: hover, press, disabled, Tab through each screen with Space and Return, and no ring after a mouse click. Report what was not checked.

---

### Task 6: Rail count cap

**Files:**

- Create: `Sources/App/Rows/CountText.swift`
- Modify: `Sources/App/Table/HomeRail.swift`
- Test: `Tests/AppUnitTests/CountTextTests.swift`

**Interfaces:**

- Produces: `enum CountText { static func capped(_ count: Int) -> String }`

- [x] **Step 1: Write the failing test**

```swift
func test_countCapsAt99() // 0 -> "0", 99 -> "99", 100 -> "99+", 5000 -> "99+"
```

- [x] **Step 2:** `make test ONLY=AppUnitTests/CountTextTests`. Expected: FAIL.
- [x] **Step 3:** Implement it; the rail badge text uses it. The accessibility label keeps the true count.
- [x] **Step 4:** `make fix`, then `make test ONLY=AppUnitTests/CountTextTests`. Expected: PASS.

---

### Task 7: Fail the check on a hand-written look

**Files:**

- Modify: `.swiftlint.yml`
- Create: `scripts/tests/checks/test_style_rules.py`
- Modify: any file the rules still report

**Interfaces:**

- Produces: custom rules `manual_font`, `literal_colour`, `manual_button_style`, severity error, `included: "Sources/App/.*\\.swift"`, `excluded: "Sources/App/(Theme|Controls)/.*"`.

| Rule | Fails on | Message |
| --- | --- | --- |
| manual_font | `.font(`, `Font.system`, `Font.custom`, `bodyFont(`, `monoFont(`, `displayFont(`, `NSFont(name:`, `NSFont(descriptor:`, `NSFont.…SystemFont` | Use `.textRole` or `theme.nsFont` |
| literal_colour | `Color(` with `.sRGB`, `hex:`, `red:`, `white:`; named `Color.` values; `NSColor(` with components or hex; `NSColor.` named values | Use a palette token |
| manual_button_style | `.buttonStyle(` | Use `.appButton`, `.chipButton` or `.rowButton` |

`Color.clear` and `NSColor.clear` pass.

- [x] **Step 1: Write the failing test**

One test per rule: write a file under a temporary `Sources/App/Screen/` with the repository's `.swiftlint.yml`, run `swiftlint lint --quiet`, and assert the rule id appears for a bad line and does not for a good one; assert the same bad line under `Sources/App/Theme/` passes. A missing `swiftlint` fails the test; it never skips.

- [x] **Step 2:** `scripts/tests/test_checks.sh`. Expected: FAIL (rules not defined).
- [x] **Step 3:** Add the rules. The CI lint job runs on Linux, where a custom rule that needs SourceKit does not run: give the rules the mode that needs no SourceKit, if the pinned version has it, and rely on the test to show they fire.
- [x] **Step 4:** `scripts/tests/test_checks.sh`, then `make fix-all`, then `make check-all`. Expected: PASS with no style violation. Fix each report by using the shared piece, with no suppression.
- [x] **Step 5:** `make test`. Expected: PASS.
- [x] **Step 6:** Review the whole change against `docs/coding-standards.md`, confirm nothing is left unused, and report every failure and skipped step. The CI result on Linux stays unverified until the user pushes.

After the user accepts: set the six rows to `completed`.
