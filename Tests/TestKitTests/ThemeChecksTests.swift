import DesignKit
import SwiftUI
import Testing
import UIKit
@testable import TestKit

private let white = Color(red: 1, green: 1, blue: 1)
private let black = Color(red: 0, green: 0, blue: 0)
private let paleGrey = Color(red: 0.85, green: 0.85, blue: 0.85)
private let deepBlue = Color(red: 0.0, green: 0.27, blue: 0.67)

/// A colour that is one value in light and another in dark, the way an asset catalog colour set is.
private func dynamic(light: UIColor, dark: UIColor) -> Color {
    Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
}

/// Black and blue on white in light, white on black in dark: passes every component pairing.
private func passingColors(textSecondary: Color? = nil, surface: Color? = nil, primary: Color? = nil) -> Theme.Colors {
    let ink = dynamic(light: .black, dark: .white)
    let paper = dynamic(light: .white, dark: .black)
    let accent = dynamic(light: UIColor(red: 0.0, green: 0.27, blue: 0.67, alpha: 1), dark: UIColor(red: 0.55, green: 0.75, blue: 1, alpha: 1))
    return Theme.Colors(
        primary: primary ?? accent, onPrimary: paper, secondary: accent, onSecondary: paper,
        background: paper, surface: surface ?? paper, surfaceVariant: paper,
        textPrimary: ink, textSecondary: textSecondary ?? ink, border: ink, focus: accent,
        success: accent, warning: accent, danger: accent, onDanger: paper
    )
}

private func theme(_ colors: Theme.Colors, label: TextStyle = .system(.body)) -> Theme {
    let body = TextStyle.system(.body)
    let fonts = Theme.Fonts(largeTitle: body, title: body, headline: body, body: body, callout: body, caption: body, label: label)
    let scale = Theme.Scale(xs: 2, s: 4, m: 8, l: 16, xl: 24)
    return Theme(colors: colors, fonts: fonts, spacing: scale, radii: scale)
}

@Suite("Contrast maths")
struct ContrastMathTests {
    @Test func blackAndWhiteAreTwentyOneToOne() {
        let w = ThemeChecks.resolve(white, .light), b = ThemeChecks.resolve(black, .light)
        #expect(abs(ThemeChecks.contrastRatio(b, on: w) - 21) < 0.01)
        #expect(abs(ThemeChecks.contrastRatio(w, on: b) - 21) < 0.01)
        #expect(abs(ThemeChecks.contrastRatio(w, on: w) - 1) < 0.0001)
    }

    @Test func luminanceFollowsWCAG() {
        #expect(ThemeChecks.relativeLuminance(1, 1, 1) == 1)
        #expect(ThemeChecks.relativeLuminance(0, 0, 0) == 0)
        #expect(abs(ThemeChecks.relativeLuminance(0.5, 0.5, 0.5) - 0.214) < 0.001)
        #expect(ThemeChecks.relativeLuminance(2, -1, 0.5) == ThemeChecks.relativeLuminance(1, 0, 0.5))
    }

    @Test func aTranslucentForegroundIsCompositedFirst() {
        let halfBlack = ThemeChecks.resolve(black.opacity(0.5), .light)
        let w = ThemeChecks.resolve(white, .light)
        let mid = ThemeChecks.resolve(Color(red: 0.5, green: 0.5, blue: 0.5), .light)
        #expect(abs(ThemeChecks.contrastRatio(halfBlack, on: w) - ThemeChecks.contrastRatio(mid, on: w)) < 0.05)
    }

    @Test func resolvingUsesTheAppearance() {
        let ink = dynamic(light: .black, dark: .white)
        #expect(ThemeChecks.resolve(ink, .light).red < 0.01)
        #expect(ThemeChecks.resolve(ink, .dark).red > 0.99)
    }
}

@Suite("Theme check")
struct ThemeCheckTests {
    @Test func aGoodThemePasses() {
        #expect(ThemeChecks.problems(for: theme(passingColors())) == [])
    }

    @Test func theMissingStandInFails() {
        let problems = ThemeChecks.problems(for: .missing)
        #expect(problems.count == 1)
        #expect(problems[0].contains("missing-theme stand-in"))
    }

    @Test func tooLightSecondaryTextFailsNamingPairAppearanceAndRatio() {
        let problems = ThemeChecks.problems(for: theme(passingColors(textSecondary: dynamic(light: UIColor(white: 0.85, alpha: 1), dark: .white))))
        #expect(problems.contains { $0.hasPrefix("textSecondary on background in light: 1.") && $0.hasSuffix("needs 4.5:1") })
        #expect(!problems.contains { $0.contains(" in dark") })
    }

    @Test func aPairThatOnlyFailsInDarkSaysDark() {
        let problems = ThemeChecks.problems(for: theme(passingColors(primary: dynamic(light: UIColor(red: 0, green: 0.27, blue: 0.67, alpha: 1), dark: UIColor(white: 0.1, alpha: 1)))))
        #expect(problems.contains("primary on background in dark: 1.20:1, needs 3.0:1"), "\(problems)")
        #expect(!problems.contains { $0.contains("in light") })
    }

    @Test func aRoleWithNoColourIsReported() {
        let problems = ThemeChecks.problems(for: theme(passingColors(surface: .clear)), schemes: [.light])
        #expect(problems.contains("surface has no colour in light: is its colour set missing from the asset catalog?"))
    }

    @Test func theAppsOwnPairsAreChecked() {
        let pair = ThemeChecks.AppPair("accentLearnt on paper", foreground: paleGrey, background: white, need: .graphic)
        let problems = ThemeChecks.problems(for: theme(passingColors()), appPairs: [pair], schemes: [.light])
        #expect(problems == ["accentLearnt on paper in light: 1.41:1, needs 3.0:1"], "\(problems)")
        let good = ThemeChecks.AppPair("blue on white", foreground: deepBlue, background: white, need: .text)
        #expect(ThemeChecks.problems(for: theme(passingColors()), appPairs: [good]) == [])
    }

    @Test func aCaption2RoleIsReportedNamingTheRole() {
        let problems = ThemeChecks.problems(for: theme(passingColors(), label: .system(.caption2, weight: .medium)), schemes: [.light])
        #expect(problems == ["The label font scales with caption 2, which Apple's accessibility audit reports as only partly following Dynamic Type: use caption or a larger style."], "\(problems)")
        let custom = theme(passingColors(), label: .custom("Avenir Next", size: 11, relativeTo: .caption2))
        #expect(ThemeChecks.problems(for: custom, schemes: [.light]).count == 1)
        #expect(ThemeChecks.problems(for: theme(passingColors(), label: .system(.caption, weight: .medium)), schemes: [.light]) == [])
    }

    @Test func increasedContrastIsNamed() {
        let problems = ThemeChecks.problems(for: theme(passingColors(textSecondary: paleGrey)), schemes: [.light], contrast: .increased)
        #expect(problems.contains { $0.hasPrefix("textSecondary on background in light, increased contrast:") })
    }
}
