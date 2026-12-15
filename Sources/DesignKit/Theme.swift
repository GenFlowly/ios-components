import SwiftUI

/// The slots every component reads: colour roles, text styles, spacing and corner radii. The library defines which
/// slots exist; each app decides what goes in them, in its own `AppTheme.swift`, and sets it once at its root view
/// with `.theme(_:)`.
public struct Theme: Sendable {
    public let colors: Colors
    public let fonts: Fonts
    public let spacing: Scale
    public let radii: Scale
    /// True only for `Theme.missing`, the stand-in components see when no app set a theme.
    public let isMissing: Bool

    public init(colors: Colors, fonts: Fonts, spacing: Scale, radii: Scale) {
        self.init(colors: colors, fonts: fonts, spacing: spacing, radii: radii, isMissing: false)
    }

    init(colors: Colors, fonts: Fonts, spacing: Scale, radii: Scale, isMissing: Bool) {
        self.colors = colors
        self.fonts = fonts
        self.spacing = spacing
        self.radii = radii
        self.isMissing = isMissing
    }
}

public extension Theme {
    /// Five steps, smallest to largest, for spacing or corner radii. The app gives every value.
    struct Scale: Sendable, Equatable {
        public let xs: CGFloat
        public let s: CGFloat
        public let m: CGFloat
        public let l: CGFloat
        public let xl: CGFloat

        public init(xs: CGFloat, s: CGFloat, m: CGFloat, l: CGFloat, xl: CGFloat) {
            self.xs = xs
            self.s = s
            self.m = m
            self.l = l
            self.xl = xl
        }

        public enum Step: String, CaseIterable, Sendable {
            case xs, s, m, l, xl
        }

        public subscript(step: Step) -> CGFloat {
            switch step {
            case .xs: xs
            case .s: s
            case .m: m
            case .l: l
            case .xl: xl
            }
        }
    }

    /// What components see when the app never called `.theme(_:)`: magenta everywhere and no spacing, so the
    /// mistake is impossible to miss. TestKit's theme check refuses it.
    static let missing: Theme = {
        let magenta = Color(red: 1, green: 0, blue: 1) // values: the missing-theme stand-in, never a real look
        let colors = Colors(
            primary: magenta, onPrimary: magenta, secondary: magenta, onSecondary: magenta,
            background: magenta, surface: magenta, surfaceVariant: magenta,
            textPrimary: magenta, textSecondary: magenta, border: magenta, focus: magenta,
            success: magenta, warning: magenta, danger: magenta, onDanger: magenta
        )
        let body = TextStyle.system(.body)
        let fonts = Fonts(largeTitle: body, title: body, headline: body, body: body, callout: body, caption: body, label: body)
        let none = Scale(xs: 0, s: 0, m: 0, l: 0, xl: 0)
        return Theme(colors: colors, fonts: fonts, spacing: none, radii: none, isMissing: true)
    }()
}

public extension EnvironmentValues {
    @Entry var theme: Theme = .missing
}

public extension View {
    /// Sets the app's theme for this view and everything inside it. Call it once, on the app's root view.
    func theme(_ theme: Theme) -> some View {
        environment(\.theme, theme)
    }
}
