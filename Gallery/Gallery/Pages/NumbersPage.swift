import ComponentKit
import DesignKit
import LocalizationKit
import SwiftUI

struct NumbersPage: View {
    var body: some View {
        GalleryScaffold(id: "numbers", title: "Plurals and numbers") {
            NumberStates()
        }
    }
}

/// The plural forms each language's translations need, and numbers spelled, grouped and shortened in each language.
struct NumberStates: View {
    @Environment(\.theme) private var theme

    var body: some View {
        StateColumn {
            ForEach(AppLanguage.all) { language in
                let locale = Locale(identifier: language.code)
                GallerySection(language.name) {
                    VStack(alignment: .leading, spacing: theme.spacing.xs) {
                        values(PluralRules.categories(for: language.code).map(\.rawValue), identifier: "sample.plural")
                        values([5, 21].map { NumberText.spelledAtSentenceStart($0, locale: locale) }, identifier: "sample.spelled")
                        values(
                            [NumberText.grouped(1_234_567, locale: locale), NumberText.compact(1_700_000, locale: locale)],
                            spoken: [NumberText.spelled(1_234_567, locale: locale), NumberText.spelled(1_700_000, locale: locale)],
                            identifier: "sample.grouped"
                        )
                    }
                    .environment(\.locale, locale)
                    .environment(\.layoutDirection, language.layoutDirection)
                }
            }
        }
    }

    /// Values side by side, each its own text, so a right-to-left value and a left-to-right one never share a line.
    /// `spoken` gives VoiceOver the words for a number written in digits.
    private func values(_ texts: [String], spoken: [String]? = nil, identifier: String) -> some View {
        Flow(spacing: .m, lineSpacing: .xs) {
            ForEach(Array(texts.enumerated()), id: \.offset) { index, text in
                Text(verbatim: text)
                    .themeFont(.body)
                    .foregroundStyle(theme.colors.textPrimary)
                    .accessibilityLabel(Text(verbatim: spoken?[index] ?? text))
                    .accessibilityIdentifier(identifier)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
