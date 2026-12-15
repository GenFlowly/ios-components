import LocalizationKit
import SwiftUI

/// The language picker, driving the gallery's own language: a choice here changes every page at once.
struct LanguagePage: View {
    @Environment(LanguageChoice.self) private var choice

    var body: some View {
        LanguagePicker(choice: choice)
            .accessibilityIdentifier("gallery.languagePage")
    }
}

/// The picker with System chosen, and with a language chosen, for the screenshot comparisons.
struct LanguagePickerStates: View {
    @State private var choice: LanguageChoice

    init(chosen code: String?) {
        let suite = "com.genflowly.components.gallery.snapshots"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        let choice = LanguageChoice(defaults: defaults, domain: suite) { ["en-US"] }
        choice.code = code
        _choice = State(initialValue: choice)
    }

    var body: some View {
        LanguagePicker(choice: choice)
    }
}
