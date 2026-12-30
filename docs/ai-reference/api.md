# ParalaXSwiftUI API (1.5.0)

Extracted from Swiftium (modal system, command cluster, `Inspector` palette).

## Types

| Symbol | What it is |
|---|---|
| `ModalShell<Icon, Title, Trailing, Content, Footer>` | Modal frame: header (40 pt icon tile radius 11, title 17 semibold, subtitle 12, trailing), body, 58 pt footer. `init(systemImage:subtitle:...)` for an SF Symbol. On iPhone (iOS, compact width) a native sheet instead: `NavigationStack`, inline title (subtitle under it), no icon tile, no footer bar; the footer is drawn twice in the bar's slots (see `ModalFooterSlot`); `trailing` header controls keep a row under the bar; the optional `bottom` builder (default EmptyView) is the footer's non-button controls, drawn on iPhone only, once, in a bar under the content (`Divider` + `HStack`, absent when EmptyView). Fonts scale with Dynamic Type on iOS (`@ScaledMetric`), fixed on Mac. One view tree for both size classes: on iOS `content` always sits in the shell's own `NavigationStack` (bar hidden on iPad), only the chrome switches, so a size-class change keeps focus, scroll, `@State`, tasks and pushed screens. A plain `NavigationStack` in the content therefore nests on iOS: use `ModalNavigationStack`. Only the header and footer set a foreground style (`ParalaXTheme.text` / `.header`); the content keeps the system one, so button labels keep their system colours (white on `.borderedProminent`, the tint on `.bordered`). |
| `ModalButtonStyle(prominent:)` | 32 pt capsule footer button; prominent = accent fill, white semibold. Disabled at 45 %. On iPhone: a plain accent label, bold when prominent, drawn only in its slot (non-prominent leading, prominent trailing; the other slot draws nothing, so no hit area). Prominent fills with `accentFill` (1.1.0; dark was `accent`, white on it only ~3.4:1). |
| `CapsuleButtonStyle()` | 1.1.0. Non-modal accent capsule: 30 pt high, 16 pt padding, white 13 pt semibold on `accentFill`; same pressed (75 %) and disabled (45 %) feedback. No `.paralaxCapsule` shorthand (`ModalButtonStyle` has none). |
| `StatusBar(trailing:progress:leading:)` | 1.2.0. 28 pt bottom strip: leading content, optional progress text with a spinner, trailing text. A shorthand without leading exists (`StatusBar(trailing:progress:)`). |
| `WhatsNewItem(symbol:title:description:)` | Unreleased. One What's New row; `id` is the title. Strings come localized from the host. |
| `WhatsNewView(title:subtitle:continueTitle:items:onContinue:)` | Unreleased. Native-style sheet content: bold centered title with an optional secondary `subtitle` caption (default nil, read after the title), rows of accent SF Symbol, headline and secondary text, scrolling; full-width prominent Continue pinned at the bottom (`accentFill`, default action). `modalSizing(.properties)`; rows are single VoiceOver elements. |
| `WhatsNew.decide(current:lastSeen:isFirstLaunch:)` | Unreleased. Pure `.show`/`.storeSilently`/`.skip`: empty current skips; `isFirstLaunch` stores silently whatever lastSeen is; else no lastSeen shows; older lastSeen (numeric compare) shows; equal or newer skips. `WhatsNew.defaultKey` is the UserDefaults key. |
| `View.whatsNew(version:title:subtitle:continueTitle:items:isFirstLaunch:defaultsKey:defaults:)` | Unreleased. Decides once on appear, stores `version` at once for `.show` and `.storeSilently`, presents `WhatsNewView` (optional `subtitle`) in a sheet; Continue or swipe-down dismisses. |
| `ModalKeyHint(key, text)` | Footer hint: key in an 11 pt chip, then its text. Draws nothing outside the `.bar` slot (iPhone). |
| `ModalFooterSlot`, `\.modalFooterSlot` | `.bar` (default), `.leading`, `.trailing`: where `ModalShell` draws its footer. Several non-prominent buttons all show leading. Other footer views (Text, Spacer) appear in both iPhone slots unless they read the value or sit in `ModalBarOnly`; a hardware-keyboard shortcut is registered by both copies of a button. |
| `ModalBarOnly { }` | Footer controls that are not buttons: drawn inline in the footer bar (iPad, Mac), nothing in an iPhone navigation bar. Pass the same controls as the shell's `bottom`. |
| `ModalNavigationStack { }`, `ModalNavigationStack(path:) { }` | `NavigationStack` for a screen inside a `ModalShell`: a plain stack on Mac; on iOS (the shell already holds a stack, reached through an internal environment router) only its content, so `navigationDestination`s push in the shell's stack. The `path:` form binds the caller's `NavigationPath` to that stack on iOS (registered on appear, never cleared, so a push does not reset it) and to its own stack on Mac: pushes and pops through the binding, and the system Back button, act in every size class. A pushed screen replaces the shell's bar items on iPhone (the shell's footer is gone there, so a pushed screen needs its own bar items). |
| `ModalLayout` | Size rule: 85 % x 88 % of the window, clamped to `minSize`, `maxWidth` and the window. Presets `.form`, `.wide`, `.properties`, `.placePart`. `stackedBelow` for the view's own stacked layout. |
| `View.modalSizing(_:)`, `\.modalWidth` | Applies a `ModalLayout` to sheet content: explicit frame from the presenting NSWindow on Mac, `PresentationSizing` from the window probe on iPad. `\.modalWidth` is the granted width. |
| `ParalaXAction` | Generic action: `id`, `title`, `label` (short cell label), `icon` (`AnyView`; `systemImage:` init), `isEnabled`, `isOn`, `disabledReason`, `subItems` (menu), `showsTitle` (1.5.0; `ActionToolbar` only, nil = the toolbar's default), `run`. Derived: `activeReason`, `help`, `isMenuOpenable`. |
| `CommandCluster(actions, columns:, narrow:)` | Two-row grid of icon-over-label cells (Mac 92 x 38, iPad 100 x 52). `columns(fitting:)` gives 3/2/1 by width; `layout(_:columns:)` returns `Cell`s (`action`, `isMore`, collision-free `id`) and turns the last cell into More on overflow. A disabled menu action does not open, nor does a disabled nested menu. On = accent 18 %, disabled = 45 % with the reason as help. |
| `ActionToolbar(groups, showsTitles:, compact:)` | `ToolbarContent` for SwiftUI's `.toolbar`: one `ToolbarItemGroup` per non-empty `[ParalaXAction]`, a fixed `ToolbarSpacer` between groups on macOS 26 / iOS 26. Placement `.primaryAction`; `.bottomBar` on iOS when `compact` (pass the horizontal size class). Icon only unless `action.showsTitle ?? showsTitles`. `subItems` = native `Menu` (the cluster's menu items), `isOn` = button-style `Toggle`, else `Button`. Title = accessibility label, `help` = help text, `activeReason` = hint, identifier `"toolbar-" + id`. |
| `FittingRows` | `Layout`: rows of `cells` subviews, only whole rows shown, last subview is a "Show all" control shown on overflow or truncation, and always when valid `fixedWidths` are given (Swiftium behaviour: the rows are a live subset). `fit(...)` is the pure row count. 1.3.0: the measured sizes and the row plan per proposal are reused across layout passes; only `updateCache` (subviews or their content changed) re-measures. |
| `ParalaXTheme` | Colour tokens (light/dark) and form metrics; `ParalaXTheme.dynamic(0xFFFFFF, 0x000000, 1, 0.5)` (light, dark, lightAlpha, darkAlpha) for app-specific tokens. |
| `View.paralaxGlass(in:)` | `glassEffect(.regular, in:)` on macOS 26 / iOS 26, `.regularMaterial` before. |
| `View.inDock()` | macOS only: a menu bar app shows in the Dock while this window is open. |

## Tokens (light / dark)

panel #F4F4F5/#252527, modal #FAFAFC/#1E1E20, field #FFFFFF/#1C1C1E, button #FFFFFF/#3A3A3D, text #1D1D1F/#ECECEE,
header #3C3C40/#D4D4D8, label #66666B/#A3A3A8, accent #0A63D6/#3D8BFF, accentFill #0A63D6/#1F6FE5 (1.1.0, fill behind white text, white on it >= 4.5:1), tint #E2ECFB / accent at 20 % (#24344D over modal),
segment #FFFFFF/#5E5E62, warning #C85A00/#FF9F0A, success #1F8A3B/#32D74B, danger #D70015/#FF453A (1.1.0, errors and destructive actions). Also from Swiftium: separator, fieldBorder,
track, zebra (translucent). Metrics: `control` 22 Mac / 30 iPad, `labelWidth` 76.

1.1.0 is additive: the `danger` token, the Send capsule and a better prominent dark contrast.
1.2.0 is additive: the status bar with a progress slot.
1.3.0 has no API change: `FittingRows` stops re-planning on every layout pass.
1.4.0 is additive: the What's New sheet (`WhatsNewView`, `.whatsNew`), and `ModalShell`'s native iPhone layout (navigation-bar actions, a bottom slot, `ModalNavigationStack`).
1.4.1 has no API change: on iPhone, `ModalShell` adds a navigation-bar item only when the footer draws a button in that slot, and its bar buttons are icon-only (an xmark for a `.cancel` role button, a checkmark for the prominent one; the text stays the accessibility label).
1.4.2 has no API change: `ModalShell` no longer sets the text colour on its content, so buttons inside a sheet keep their system label colours.
1.5.0 is additive: `ActionToolbar`, a native toolbar built from `ParalaXAction`, and `ParalaXAction.showsTitle`.

