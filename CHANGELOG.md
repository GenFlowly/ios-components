# Changelog

Every release has the four sections below. **Upgrade notes** says what an app must do when it takes the release,
or "None". The weekly upgrade PR copies them into its description.

## Unreleased

### Added
- Nothing yet.

### Changed
- Nothing yet.

### Fixed
- Nothing yet.

### Upgrade notes
- None.

## 1.0.2 (2026-12-21)

### Added
- `UITestKit`: `WALK_PART=1/2` runs one of N equal parts of the walk, so CI can split it across jobs; the parts
  together are the whole walk. The library's CI walks the gallery in two parts beside the package job.

### Changed
- `UITestKit`: a `WALK_ONLY` name that isn't a configuration stops the walk instead of being skipped.
- The gallery's five per-language page audits are gone. The walk audits every page in all 12 configurations, so
  they only repeated it, at the cost of about 15 minutes of CI. The difference: they scrolled each page, while the
  walk audits what's on screen.
- The library's CI on pushes and PRs runs only the fast checks: scripts, imports, translations, the package's tests
  and the gallery's unit and screenshot tests, with the coverage gate. The gallery's UI tests and its audit walk move
  to `nightly.yml`, which runs every night and by hand, and blocks nothing.

### Fixed
- `UITestKit`: contrast the audit can't tie to an element is set aside wherever it appears, not only under a tab bar.
  It's text in a system fade or partly off screen, such as a row's last line cut by the bottom edge of the screen,
  which failed the gallery's walk in Hindi on the iOS 27.2 runtime. Text that really fails contrast is an element.
- The gallery and its tests load one copy of `DesignKit` instead of three. The test target linked `DesignKit`,
  which the app links too, so Xcode built that product as a framework but still linked the `DesignKit` target into
  the app (through `ComponentKit`, `LocalizationKit` and `GestureKit`) and into the tests (through `TestKit`). Each
  copy had its own theme key, and a theme set in a test drew magenta in the app's views. The test target now links
  only `TestKit`, so Xcode builds the shared target once, and the gallery's workaround for it is gone.
- `Pager`: an item taller than the one on show no longer runs over the buttons while it slides in. The pager's
  height moves from one item's to the other's in step with the swipe, and cuts both off at its bottom edge until
  the taller one fits, so nothing below it jumps when the swipe settles, whether it moves on or goes back. Paging
  with the buttons grows or shrinks it the same way.
- CI's coverage gate blocks again. It reads the raw counters of the package's and the gallery's test runs (the
  template's `coverage_gate.py --derived-data`) instead of Xcode's report, which left a different package module out
  of the gallery's run each time, so a module could read as almost untested: ComponentKit at 10.84% instead of about
  94%. `coverage.json` names the gallery app's folder, `Gallery/Gallery/`.
- The gallery's screenshots no longer show short lines just outside both ends of every capsule, such as `StatusPill`'s.
  They were drawn from the hosted view's layer on its own, which draws a capsule's border differently from the screen.
  They're now drawn through a window with `drawHierarchy`, the way the app draws, a band at a time, as a single draw
  over about 8,000 pixels tall comes back empty. Animations hold still at their start, so a spinner draws the same
  every time. Every reference is recorded again on CI's simulator.
- The nightly UI tests pass on a slow runner. The toast test reads the Undo buttons' frames from one snapshot of the
  gallery instead of a query per frame, which took long enough for the new toast to leave by itself between counting
  the buttons and reading the last one. A failed UI test or walk part runs once more before it counts, as the
  runner's simulator now and then fails to launch or stop the gallery.

### Upgrade notes
- None.

## 1.0.1 (2026-12-15)

### Added
- None.

### Changed
- The 85% coverage gate leaves out `UITestKit`, whose code runs only inside UI tests, where Xcode records no
  coverage for a package that only a UI test bundle links (README, rule 6).

### Fixed
- `UITestKit`: the walk sets aside "may be clipped at larger Dynamic Type sizes" on Japanese text
  (`AuditFilter.isJapaneseWrapMisread`). The audit predicts it, but the text wraps with nothing cut at the largest
  sizes, such as `LanguagePicker`'s "日本語（iPhoneの設定）", which failed the starter's walk on Xcode 27.2. The
  gallery's own allowance for it is gone.

### Upgrade notes
- None.

## 1.0.0 (2026-12-15)

The first release.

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
  and `LoadingStateView`. Their text is in the nine languages. A text `ValueRow` gives VoiceOver its title as the
  label and its value as the value. At accessibility text sizes a toast's action goes under its message, and a
  status pill is a rounded rectangle, so wrapped text keeps its corners.
- `LocalizationKit`: `AppLanguage` (the nine languages, each named in itself), `LanguageChoice` (kept as iOS's
  `AppleLanguages`), `LanguagePicker`, `PluralRules` and `NumberText`; `LocalizedStringResource.string(in:)`, the
  text a component takes, in the language of the view's `\.locale`, so it follows an in-app language change.
- Gallery pages for every component, in every state, with screenshot comparisons, UI tests and Apple's
  accessibility audit in English, Hindi, Bengali and Arabic.
- `TestKit`: `ThemeChecks.problems(for:)` also refuses a text role that scales with caption 2, which Apple's
  accessibility audit reports as only partly following Dynamic Type.
- `UITestKit`: the bounded-string walk leaves the nine languages' own names ("Español", "日本語") alone, as a
  Language row or the language list shows them (`HardcodedText.languageNames`). `AuditFilter.isTallScriptMisread`
  sets aside what the audit misreads in Hindi and Bengali: clipping on their vowel signs, also when it can't name
  the element, and contrast on their thin strokes. It replaces `isTallScriptOverhang`. Contrast the audit can't tie
  to an element is set aside under a tab bar, like element detection: it's text in the bar's scroll-edge fade.

### Changed
- None: the first release.

### Fixed
- None: the first release.

### Upgrade notes
- None: the first release.
