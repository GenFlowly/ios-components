import DesignKit
import SwiftUI

/// Every colour role on the background it's drawn on, every text role, and the spacing and radius scales.
struct ThemePage: View {
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.l) {
                section("Colours") {
                    ForEach(Theme.Colors.componentPairs, id: \.self) { pair in
                        Text(verbatim: pair.description)
                            .accessibilityIdentifier("sample.pair")
                            .themeFont(.body)
                            .foregroundStyle(theme.colors[pair.foreground])
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(theme.spacing.m)
                            .background(theme.colors[pair.background], in: RoundedRectangle(cornerRadius: theme.radii.m))
                            .overlay(RoundedRectangle(cornerRadius: theme.radii.m).strokeBorder(theme.colors.border))
                    }
                }
                section("Text") {
                    ForEach(Theme.Fonts.Role.allCases, id: \.self) { role in
                        Text(verbatim: role.rawValue).themeFont(role).foregroundStyle(theme.colors.textPrimary)
                            .accessibilityIdentifier("sample.font")
                    }
                }
                section("Spacing and radii") {
                    ForEach(Theme.Scale.Step.allCases, id: \.self) { step in
                        HStack(spacing: theme.spacing.m) {
                            Text(verbatim: step.rawValue).themeFont(.caption).foregroundStyle(theme.colors.textSecondary)
                                .accessibilityIdentifier("sample.scale")
                            RoundedRectangle(cornerRadius: theme.radii[step])
                                .fill(theme.colors.primary)
                                .frame(width: theme.spacing[step] * 4, height: theme.spacing[step] * 2)
                                .accessibilityHidden(true)
                        }
                    }
                }
            }
            .padding(theme.spacing.l)
        }
        .background(theme.colors.background)
        .navigationTitle(Text(verbatim: "Theme"))
        .accessibilityIdentifier("gallery.themePage")
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.s) {
            Text(verbatim: title).themeFont(.headline).foregroundStyle(theme.colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("gallery.section")
            content()
        }
    }
}
