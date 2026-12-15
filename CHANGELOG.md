# Changelog

Every release has the four sections below. **Upgrade notes** says what an app must do when it takes the release,
or "None". The weekly upgrade PR copies them into its description.

## Unreleased

### Added
- The package with `DesignKit`, `ComponentKit`, `GestureKit`, `LocalizationKit`, `TestKit` and `UITestKit`, the
  gallery app, the import check (`dependencies.json`) and the values check.
- GestureKit: `edgeSwipe` (back or open a menu from the leading-edge strip), `Pager` (sideways paging with a label
  and rubber band) and `SwipeToDeleteRow`, each requiring at least one VoiceOver, button or context menu
  alternative. The rules (`EdgeSwipeRules`, `PagerRules`, `SwipeRowRules`, `SwipeCommit`, `RubberBand`) are public
  for apps with their own gestures. Text in the nine languages.
- `ComponentKit`: `ValueRow`, `ToggleRow`, `LinkRow`, `OptionRow` and `RowGroup`; `ActionButton` (primary,
  secondary, destructive, with a loading state); `IconButton`, which needs a label to compile; `Toast` with
  `.toast(_:)` and Undo; `DeleteConfirmation` with `.deleteConfirmation(isPresented:…)`; `FlowLayout` and `Flow`;
  `StepProgress`, `StepDots`, `StepBar` and `IndeterminateBar`; `StatusPill`; `EmptyStateView`, `ErrorStateView`
  and `LoadingStateView`. Their text is in the nine languages.
- `LocalizationKit`: `AppLanguage` (the nine languages, each named in itself), `LanguageChoice` (kept as iOS's
  `AppleLanguages`), `LanguagePicker`, `PluralRules` and `NumberText`.
- Gallery pages for every component, in every state, with screenshot comparisons, UI tests and Apple's
  accessibility audit in English, Hindi, Bengali and Arabic.

### Changed
- Nothing yet.

### Fixed
- Nothing yet.

### Upgrade notes
- None.
