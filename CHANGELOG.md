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

### Changed
- Nothing yet.

### Fixed
- Nothing yet.

### Upgrade notes
- None.
