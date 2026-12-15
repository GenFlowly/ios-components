import DesignKit
import SwiftUI

/// Holds an app's theme to WCAG AA: every pairing the library's components draw, plus the app's own pairings, in
/// light and dark; and its text roles to Dynamic Type styles Apple's accessibility audit accepts. Use it in the app's
/// unit tests:
///
///     #expect(ThemeChecks.problems(for: .app, appPairs: AppTheme.pairs).isEmpty)
public enum ThemeChecks {
    /// A pairing of the app's own colours, for app-only colours the library's roles don't cover.
    public struct AppPair: Sendable {
        public let name: String
        public let foreground: Color
        public let background: Color
        public let need: ContrastPair.Need

        public init(_ name: String, foreground: Color, background: Color, need: ContrastPair.Need) {
            self.name = name
            self.foreground = foreground
            self.background = background
            self.need = need
        }
    }

    /// Everything wrong with a theme, one line each, naming the pair, the appearance and the ratio. Empty means
    /// the theme passes.
    public static func problems(
        for theme: Theme,
        appPairs: [AppPair] = [],
        schemes: [ColorScheme] = [.light, .dark],
        contrast: ColorSchemeContrast = .standard
    ) -> [String] {
        if theme.isMissing {
            return ["The theme is the missing-theme stand-in: build the app's Theme in AppTheme.swift and set it with .theme(_:)."]
        }
        var problems: [String] = []
        for role in Theme.Fonts.Role.allCases where theme.fonts[role].relativeTo == .caption2 {
            problems.append("The \(role.rawValue) font scales with caption 2, which Apple's accessibility audit reports as only partly following Dynamic Type: use caption or a larger style.")
        }
        for scheme in schemes {
            let appearance = name(of: scheme, contrast)
            for role in Theme.Colors.Role.allCases where resolve(theme.colors[role], scheme, contrast).opacity == 0 {
                problems.append("\(role.rawValue) has no colour in \(appearance): is its colour set missing from the asset catalog?")
            }
            let pairs = Theme.Colors.componentPairs.map { (String(describing: $0), theme.colors[$0.foreground], theme.colors[$0.background], $0.need) }
                + appPairs.map { ($0.name, $0.foreground, $0.background, $0.need) }
            for (pair, foreground, background, need) in pairs {
                let ratio = contrastRatio(resolve(foreground, scheme, contrast), on: resolve(background, scheme, contrast))
                if ratio < need.rawValue {
                    problems.append("\(pair) in \(appearance): \(String(format: "%.2f", ratio)):1, needs \(String(format: "%.1f", need.rawValue)):1")
                }
            }
        }
        return problems
    }

    /// The WCAG contrast ratio of a colour drawn on another. A translucent foreground is composited onto the
    /// background first.
    public static func contrastRatio(_ foreground: Color.Resolved, on background: Color.Resolved) -> Double {
        let alpha = Double(foreground.opacity)
        func blend(_ f: Float, _ b: Float) -> Double { alpha * Double(f) + (1 - alpha) * Double(b) }
        let top = relativeLuminance(blend(foreground.red, background.red), blend(foreground.green, background.green), blend(foreground.blue, background.blue))
        let bottom = relativeLuminance(Double(background.red), Double(background.green), Double(background.blue))
        return (max(top, bottom) + 0.05) / (min(top, bottom) + 0.05)
    }

    /// WCAG relative luminance of gamma-encoded sRGB components.
    public static func relativeLuminance(_ red: Double, _ green: Double, _ blue: Double) -> Double {
        func linear(_ c: Double) -> Double {
            let c = min(max(c, 0), 1)
            return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    public static func resolve(_ color: Color, _ scheme: ColorScheme, _ contrast: ColorSchemeContrast = .standard) -> Color.Resolved {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        environment._colorSchemeContrast = contrast
        return color.resolve(in: environment)
    }

    static func name(of scheme: ColorScheme, _ contrast: ColorSchemeContrast) -> String {
        let base = scheme == .dark ? "dark" : "light"
        return contrast == .increased ? "\(base), increased contrast" : base
    }
}
