<!-- ios-components:theme:start -->
## Theme (from the component library; a library upgrade rewrites this block)

The component library holds no colours, fonts or sizes. This app defines them, and components read them.

- Never write a colour, hex value, font size, spacing or corner radius number in a view. Use the theme's roles:
  `theme.colors.primary`, `.themeFont(.body)`, `theme.spacing.m`, `theme.radii.l`, with
  `@Environment(\.theme) private var theme`.
- The palette lives in this app's asset catalog: one colour set per colour, any name, each with an Any (light) and a
  Dark appearance. `AppTheme.swift` maps the palette to the library's roles: `primary`, `onPrimary`, `secondary`,
  `onSecondary`, `background`, `surface`, `surfaceVariant`, `textPrimary`, `textSecondary`, `border`, `focus`,
  `success`, `warning`, `danger`, `onDanger`. Fonts, spacing and radii are set there too.
- To change how the app looks, change the palette or the mapping in `AppTheme.swift`. Never the library.
- A new colour is a new colour set with light and dark values. Map it to a role, or use it as an app-only colour
  and add its pairings to the app's contrast list (`ThemeChecks.AppPair`).
- Every colour has light and dark values, unless the app locks its appearance in Info.plist.
- After any colour change, run the unit tests: the theme check (`ThemeChecks.problems(for:)`) must be empty. When a
  pair falls below WCAG AA (4.5:1 for text, 3:1 for graphics), fix the colour, never the check.
- Text styles follow Dynamic Type. A custom font is `.custom(name, size:, relativeTo:)` so it still scales. Never
  caption 2: Apple's audit reports it as only partly following Dynamic Type, and the theme check refuses it.
- Need a role the library doesn't have? Use an app-only colour. When a second app needs the same role, propose it
  for the library.
<!-- ios-components:theme:end -->
