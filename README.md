# iOS components

Tested SwiftUI building blocks for GenFlowly iOS apps. New apps made from the
[iOS app template](https://github.com/GenFlowly/ios-app-template) depend on this package at a pinned version.

The library holds **no colours, fonts or sizes**. It defines the slots (colour roles, text styles, spacing, radii)
and each app fills them with its own palette, in light and dark. Components read only those roles.

## Modules

| Module | Holds | Depends on |
| -- | -- | -- |
| `DesignKit` | The theme's slots and how components read them | nothing |
| `LocalizationKit` | The in-app language picker, plural and number helpers | DesignKit |
| `ComponentKit` | Shared components: rows, buttons, a message with Undo, a delete confirmation, a wrapping layout, progress, a status pill, empty, error and loading screens | DesignKit, LocalizationKit |
| `GestureKit` | Edge swipe, pager, swipe-to-delete row | DesignKit |
| `TestKit` | Contrast checks over an app's theme, screenshot helpers | DesignKit |
| `UITestKit` | The screen walk with Apple's accessibility audit | XCTest only |

`dependencies.json` holds the same table; the template's `check_dependencies.py` fails on any other import.

The **gallery app** (`Gallery/`) shows every component in every state, and is the iOS Storybook. On every push, CI runs
the package's tests and the gallery's unit and screenshot tests, and the coverage gate reads both runs' raw counters,
so the gallery's tests count towards every module they draw. The gallery's UI tests and its audit walk run every night
(`nightly.yml`), and by hand before a release. Screenshot references are recorded on CI's simulator, since other iOS
versions draw some system controls differently: run `nightly.yml` by hand with "record" on, check the images in its
`snapshots` artifact, and commit them.

## Rules

1. A component joins when it's commonly used (TIL and Unbiase AI each have their own version, or a second new app
   needs it), or when it has behaviour worth testing. No thin wrappers around SwiftUI controls.
2. No per-app flags. A component that would need one stays in the app.
3. Components use theme roles only. `scripts/check_values.py` fails on any colour, font size or spacing value.
4. Accessibility is part of each API: a required label, 44×44 tap targets, Dynamic Type, Reduce Motion, and a
   VoiceOver alternative for every gesture.
5. Dependencies go one way: the library depends on nothing from the template. CI reuses the template's scripts.
6. 85% line coverage per module, except `UITestKit` (`coverage.json` leaves it out; decided 2026-12-15). Its code
   runs only inside UI tests, and Xcode doesn't record coverage for a package that only a UI test bundle links: the
   counters are compiled in, but the report drops its files. Its rules (`AuditFilter`, `WalkConfiguration`,
   `HardcodedText`) are unit-tested to 100%, and the starter's and the gallery's walks run the rest.
   Every user-facing string in the nine languages, under the template's rules.

## Working on the library

```sh
git config core.hooksPath .githooks
python3 scripts/check_values.py
python3 ../ios-app-template/scripts/check_dependencies.py --package-dir .
python3 -m unittest discover -s scripts/tests -p 'test_*.py'
xcodebuild test -scheme IOSComponents-Package -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
xcodebuild test -project Gallery/Gallery.xcodeproj -scheme Gallery -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```

Releases: semver tags, and a CHANGELOG entry with upgrade notes. A new theme role is a major release whose notes
name the value each app must add.
