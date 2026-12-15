import DesignKit
import SwiftUI

/// The in-app language list, for a Language screen pushed from Settings. System comes first, with the language the
/// device gives under it, then every language in its own name, a check on the one in use. Tapping a row changes
/// `choice` at once; with the root view's locale and layout direction set from `choice`, every screen, this one
/// included, is built again in the new language.
///
/// Rows carry the identifiers `languagePicker.system` and `languagePicker.<code>` for UI tests.
public struct LanguagePicker: View {
    @Bindable private var choice: LanguageChoice
    @Environment(\.theme) private var theme

    public init(choice: LanguageChoice) {
        self.choice = choice
    }

    public var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.xl) {
                card {
                    LanguageRow(
                        name: Text("System", bundle: .module, comment: "First row of the language list: follow the device's language setting. Short, under 20 characters."),
                        detail: Text("\(choice.systemLanguage.name), from your iPhone", bundle: .module, comment: "Under System in the language list: the language the device's setting gives. %@ is that language's own name, such as Español. Under 40 characters plus the name."),
                        isChosen: choice.code == nil
                    ) {
                        choice.code = nil
                    }
                    .accessibilityIdentifier("languagePicker.system")
                }
                card {
                    ForEach(Array(choice.languages.enumerated()), id: \.element.id) { index, language in
                        if index > 0 {
                            Divider().overlay(theme.colors.border).padding(.leading, theme.spacing.l)
                        }
                        LanguageRow(name: Text(spoken(language)), isChosen: choice.code == language.code) {
                            choice.code = language.code
                        }
                        .accessibilityIdentifier("languagePicker.\(language.code)")
                    }
                }
            }
            .padding(theme.spacing.l)
        }
        .background(theme.colors.background)
        .navigationTitle(Text("Language", bundle: .module, comment: "Title of the screen that lists the languages the app can show its text in. One word, under 20 characters."))
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .background(theme.colors.surface, in: RoundedRectangle(cornerRadius: theme.radii.l, style: .continuous))
    }

    /// The name, spoken by VoiceOver in its own language, so "Español" isn't read as English.
    private func spoken(_ language: AppLanguage) -> AttributedString {
        var text = AttributedString(language.name)
        text.languageIdentifier = language.code
        return text
    }
}

/// One row of the language list.
private struct LanguageRow: View {
    let name: Text
    var detail: Text?
    let isChosen: Bool
    let choose: () -> Void
    @Environment(\.theme) private var theme

    var body: some View {
        Button(action: choose) {
            HStack(spacing: theme.spacing.s) {
                VStack(alignment: .leading, spacing: theme.spacing.xs) {
                    name
                        .themeFont(isChosen ? .headline : .body)
                        .foregroundStyle(theme.colors.textPrimary)
                    if let detail {
                        detail
                            .themeFont(.callout)
                            .foregroundStyle(theme.colors.textSecondary)
                    }
                }
                Spacer(minLength: theme.spacing.s)
                if isChosen {
                    Image(systemName: "checkmark")
                        .themeFont(.headline)
                        .foregroundStyle(theme.colors.primary)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, theme.spacing.l)
            .padding(.vertical, theme.spacing.m)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading) // values: minimum tap target
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
