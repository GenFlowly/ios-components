<!-- ios-components:components:start -->
## Components (from the component library; a library upgrade rewrites this block)

Look here before writing a view, and use a library component when one fits. When an app needs a component another app
also has, propose it for the library instead of copying it. The app's own views follow the library's rules: a label on
every control, tap targets of 44 × 44 points or more, text that grows with Dynamic Type, Reduce Motion respected, and
another way to do anything a gesture does.

Components take their text already localized, as a `String`, and so should `.navigationTitle`. Pass
`LocalizedStringResource("…", comment: "…").string(in: locale)`, with `locale` from `@Environment(\.locale)`, so the
text follows the in-app language choice at once, on screens under the one showing too. `String(localized:)` stays in
the language the app launched in, and a `Text` title isn't redrawn on a screen that's covered.

This list is generated from the components' doc comments (`scripts/components_block.py`).

### ComponentKit

- `ActionButton`: A button with a visible title: the main action on a screen, a secondary one beside it, or a destructive one.
- `DeletePhase`: Where a delete that was asked about stands.
- `DeleteConfirmation`: Asks before a delete that can't be undone: a title, what will be lost, why the last attempt failed if it did, then Cancel and Delete.
- `.deleteConfirmation(…)`: Presents a `DeleteConfirmation` in a sheet sized to it.
- `FlowLayout`: Lays views out along a line and wraps to a new line when the next one doesn't fit, like words in a sentence: chips, tags, choice buttons.
- `Flow`: Views on wrapping lines, spaced with the theme's spacing steps.
- `IconButton`: A button that shows only an icon.
- `StepProgress`: Where someone is in a run of steps, counted from 1: "step 2 of 3".
- `StepDots`: A dot for each step, filled up to the current one.
- `StepBar`: A bar for the bottom of a step-by-step flow, often on top of the keyboard: where the person is, and a button for the next step, which says Done on the last.
- `IndeterminateBar`: A sliding segment for work of unknown length, centred in a 44-point row so VoiceOver's focus can land on it.
- `RowGroup`: Rows on one surface card, a hairline between each, with an optional heading above and a note below, as a group in a settings screen.
- `ValueRow`: A label with its value beside it.
- `ToggleRow`: A setting that's on or off: a title, an optional line about it, and a switch in the theme's primary colour.
- `LinkRow`: A row that opens another screen: a title, the current value if there is one, and a chevron pointing forward (left in right-to-left languages).
- `OptionRow`: One choice in a list where one is picked, such as a language or a sort order: a title, an optional line under it, and a check on the chosen one.
- `EmptyStateView`: What a screen shows when it has nothing yet: a symbol, a title, a line on how to add something, and an optional button that does it.
- `ErrorStateView`: What a screen shows when its content couldn't load: a warning symbol, what went wrong, and Try again.
- `LoadingStateView`: What a screen shows while its content loads: a spinner and what's loading.
- `StatusPill`: A small rounded status beside a title: "Connected", "Not set up", "Needs attention".
- `Toast`: A short message that confirms something happened, optionally with one action such as Undo.
- `ToastView`: How a toast looks: the message in the background colour on a text-coloured bar, an optional symbol before it and an optional action after it, or under it at accessibility text sizes.
- `.toast(…)`: Shows `toast` at the bottom of this view, announces it to VoiceOver, and takes it away after its duration or once its action runs.

### GestureKit

- `EdgeSwipeAlternative`: Another way to do what an edge swipe does, for people who don't swipe: VoiceOver, Switch Control, Voice Control or a pointer.
- `PagerAlternative`: Another way to page than swiping.
- `SwipeToDeleteAlternative`: Another way to delete a row than swiping it.
- `EdgeSwipeAction`: What an edge swipe does, named for its alternatives: the toolbar button's label and icon, and the VoiceOver action.
- `EdgeSwipePhase`: Where an edge swipe has got to, for a view that follows the finger (a menu sliding in).
- `.edgeSwipe(…)`: Runs `perform` when a swipe that starts in the strip along the leading edge (`EdgeSwipeRules.strip`) goes through: carried past 30% of the width, or flicked.
- `Pager`: Items shown one at a time, paged with a sideways drag.
- `SwipeToDeleteRow`: A row that a short swipe toward the leading edge parks on a Delete button, and a long swipe deletes.

### LocalizationKit

- `AppLanguage`: A language an app ships, named in itself ("Español", "日本語"), so a person finds their own without reading another.
- `LanguageChoice`: The language a person chose for the app, or nil for System (follow the device).
- `LanguagePicker`: The in-app language list, for a Language screen pushed from Settings.
- `NumberText`: Numbers as text in the app's language: in words ("five minutes"), grouped ("1,234,567"; "12,34,567" in Hindi), or short ("1.7M", "170万").
- `PluralCategory`: A plural form, as String Catalogs name them.
- `PluralRules`: The plural forms of the nine languages, from the Unicode CLDR rules for whole numbers.
<!-- ios-components:components:end -->
