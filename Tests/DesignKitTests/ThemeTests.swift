import SwiftUI
import Testing
@testable import DesignKit

/// Distinct colours per role, so a mix-up between two roles shows.
func sampleColors() -> Theme.Colors {
    let shades = Theme.Colors.Role.allCases.enumerated().map { Color(white: Double($0.offset) / 20) }
    return Theme.Colors(
        primary: shades[0], onPrimary: shades[1], secondary: shades[2], onSecondary: shades[3],
        background: shades[4], surface: shades[5], surfaceVariant: shades[6],
        textPrimary: shades[7], textSecondary: shades[8], border: shades[9], focus: shades[10],
        success: shades[11], warning: shades[12], danger: shades[13], onDanger: shades[14]
    )
}

func sampleFonts() -> Theme.Fonts {
    Theme.Fonts(
        largeTitle: .system(.largeTitle, design: .rounded, weight: .bold),
        title: .system(.title, weight: .bold),
        headline: .system(.headline),
        body: .custom("Georgia", size: 17, relativeTo: .body),
        callout: .system(.callout),
        caption: .custom("Georgia", size: 12, relativeTo: .caption, weight: .medium),
        label: .system(.caption2, design: .monospaced)
    )
}

func sampleTheme() -> Theme {
    Theme(
        colors: sampleColors(),
        fonts: sampleFonts(),
        spacing: .init(xs: 2, s: 4, m: 8, l: 16, xl: 24),
        radii: .init(xs: 2, s: 4, m: 8, l: 12, xl: 20)
    )
}

@Suite("Colour roles")
struct ColorRoleTests {
    @Test func everyRoleReadsItsOwnColour() {
        let colors = sampleColors()
        let byProperty: [Theme.Colors.Role: Color] = [
            .primary: colors.primary, .onPrimary: colors.onPrimary, .secondary: colors.secondary, .onSecondary: colors.onSecondary,
            .background: colors.background, .surface: colors.surface, .surfaceVariant: colors.surfaceVariant,
            .textPrimary: colors.textPrimary, .textSecondary: colors.textSecondary, .border: colors.border, .focus: colors.focus,
            .success: colors.success, .warning: colors.warning, .danger: colors.danger, .onDanger: colors.onDanger,
        ]
        #expect(byProperty.count == Theme.Colors.Role.allCases.count)
        for role in Theme.Colors.Role.allCases {
            #expect(colors[role] == byProperty[role], "\(role)")
        }
        #expect(Set(Theme.Colors.Role.allCases.map { colors[$0] }).count == 15)
    }

    @Test func thereAreFifteenRoles() {
        #expect(Theme.Colors.Role.allCases.map(\.rawValue) == [
            "primary", "onPrimary", "secondary", "onSecondary", "background", "surface", "surfaceVariant",
            "textPrimary", "textSecondary", "border", "focus", "success", "warning", "danger", "onDanger",
        ])
    }
}

@Suite("Contrast pairs")
struct ContrastPairTests {
    @Test func componentsDrawNineteenPairings() {
        let pairs = Theme.Colors.componentPairs
        #expect(pairs.count == 19)
        #expect(Set(pairs).count == pairs.count)
    }

    @Test func textOnEveryBackgroundNeedsTextContrast() {
        let pairs = Set(Theme.Colors.componentPairs)
        for text in [Theme.Colors.Role.textPrimary, .textSecondary] {
            for background in [Theme.Colors.Role.background, .surface, .surfaceVariant] {
                #expect(pairs.contains(ContrastPair(text, on: background, need: .text)))
            }
        }
        #expect(pairs.contains(ContrastPair(.onPrimary, on: .primary, need: .text)))
        #expect(pairs.contains(ContrastPair(.onSecondary, on: .secondary, need: .text)))
        #expect(pairs.contains(ContrastPair(.onDanger, on: .danger, need: .text)))
        #expect(pairs.contains(ContrastPair(.danger, on: .surface, need: .text)))
    }

    @Test func graphicsNeedThreeToOne() {
        let graphics = Theme.Colors.componentPairs.filter { $0.need == .graphic }
        #expect(graphics.count == 8)
        #expect(Set(graphics.map(\.foreground)) == [.primary, .focus, .success, .warning])
        #expect(ContrastPair.Need.text.rawValue == 4.5)
        #expect(ContrastPair.Need.graphic.rawValue == 3.0)
    }

    @Test func aPairDescribesItselfByRole() {
        #expect(ContrastPair(.textSecondary, on: .surface, need: .text).description == "textSecondary on surface")
    }
}

@Suite("Text styles")
struct TextStyleTests {
    @Test func systemStylesFollowDynamicType() {
        #expect(TextStyle.system(.body).font == Font.system(.body))
        #expect(TextStyle.system(.title, design: .rounded, weight: .bold).font == Font.system(.title, design: .rounded, weight: .bold))
    }

    @Test func customFontsScaleRelativeToAStyle() {
        #expect(TextStyle.custom("Georgia", size: 17, relativeTo: .body).font == Font.custom("Georgia", size: 17, relativeTo: .body))
        #expect(TextStyle.custom("Georgia", size: 12, relativeTo: .caption, weight: .medium).font
            == Font.custom("Georgia", size: 12, relativeTo: .caption).weight(.medium))
    }

    @Test func everyRoleReadsItsOwnStyle() {
        let fonts = sampleFonts()
        let expected: [Theme.Fonts.Role: TextStyle] = [
            .largeTitle: fonts.largeTitle, .title: fonts.title, .headline: fonts.headline, .body: fonts.body,
            .callout: fonts.callout, .caption: fonts.caption, .label: fonts.label,
        ]
        for role in Theme.Fonts.Role.allCases {
            #expect(fonts[role] == expected[role], "\(role)")
        }
    }

    @Test(arguments: [
        (Font.TextStyle.largeTitle, UIFont.TextStyle.largeTitle), (.title, .title1), (.title2, .title2), (.title3, .title3),
        (.headline, .headline), (.subheadline, .subheadline), (.callout, .callout), (.footnote, .footnote),
        (.caption, .caption1), (.caption2, .caption2), (.body, .body),
    ])
    func eachStyleMapsToItsUIKitStyle(style: Font.TextStyle, expected: UIFont.TextStyle) {
        #expect(TextStyle.system(style).uiTextStyle == expected)
    }
}

@Suite("Scales")
struct ScaleTests {
    @Test func everyStepReadsItsValue() {
        let scale = Theme.Scale(xs: 1, s: 2, m: 3, l: 4, xl: 5)
        #expect(Theme.Scale.Step.allCases.map { scale[$0] } == [1, 2, 3, 4, 5])
    }
}

@Suite("Theme in the environment")
@MainActor
struct ThemeEnvironmentTests {
    final class Seen { var theme: Theme? }

    struct Probe: View {
        @Environment(\.theme) private var theme
        let seen: Seen
        var body: some View {
            seen.theme = theme
            return Text(verbatim: "probe").themeFont(.body)
        }
    }

    @Test func withoutATheme_componentsSeeTheMissingStandIn() {
        #expect(EnvironmentValues().theme.isMissing)
        #expect(Theme.missing.spacing == Theme.Scale(xs: 0, s: 0, m: 0, l: 0, xl: 0))
        let seen = Seen()
        _ = ImageRenderer(content: Probe(seen: seen)).uiImage
        #expect(seen.theme?.isMissing == true)
    }

    @Test func theRootSetsItOnceForEverythingInside() {
        let seen = Seen()
        _ = ImageRenderer(content: VStack { Probe(seen: seen) }.theme(sampleTheme())).uiImage
        #expect(seen.theme?.isMissing == false)
        #expect(seen.theme?.spacing.l == 16)
        #expect(seen.theme?.radii.xl == 20)
        #expect(seen.theme?.colors.primary == sampleColors().primary)
    }
}
