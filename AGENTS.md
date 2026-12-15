# Working on the iOS component library

This package is what new GenFlowly iOS apps build their screens from. Read README.md first.

## Rules

- Never write a colour, hex value, font size, spacing or corner radius number. Use theme roles
  (`theme.colors.primary`, `theme.fonts.body`, `theme.spacing.m`). Run `python3 scripts/check_values.py`.
  A number that isn't a look (the 44 pt tap target, a gesture's commit distance) gets `// values: <why>`.
- A module imports only what its row in `dependencies.json` allows.
- Add a component only when it's commonly used or has behaviour worth testing. No per-app flags.
- Every control has an accessibility label in its API; tap targets are 44×44 or more; text follows Dynamic Type;
  animations respect Reduce Motion; every gesture has a VoiceOver action, button or context menu alternative.
- Every user-facing string goes through the module's String Catalog with a comment, in all nine languages:
  English, Chinese (Simplified), Hindi, Spanish, Bengali, French, Arabic, Portuguese (Brazil) and Japanese.
- Logic goes in plain types with unit tests. Each component gets a gallery page showing every state, screenshot
  comparisons, and the gallery audit.
- 85% line coverage per module. `UITestKit` is the one exemption, as Xcode can't measure code that runs only inside
  UI tests (README, rule 6). Never lower the threshold or add another exclusion; add tests.
- A public API change is a major version. A new theme role is a major version whose CHANGELOG notes name the value
  each app must add.
- Nothing here depends on the template's code. Swift 6, strict concurrency, iOS 18 minimum.

## Before finishing

```sh
python3 scripts/check_values.py
python3 ../ios-app-template/scripts/check_dependencies.py --package-dir .
python3 -m unittest discover -s scripts/tests -p 'test_*.py'
xcodebuild test -scheme IOSComponents-Package -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
xcodebuild test -project Gallery/Gallery.xcodeproj -scheme Gallery -destination 'platform=iOS Simulator,name=iPhone 18 Pro'
```
