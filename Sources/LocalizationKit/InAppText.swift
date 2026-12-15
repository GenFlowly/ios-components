import Foundation

public extension LocalizedStringResource {
    /// The string in `locale`'s language, for a component that takes text already localized (a row's title, a
    /// button's). In a view, pass `\.locale`: the root view sets it from the person's `LanguageChoice`, so the text
    /// follows a change of language at once, where `String(localized:)` stays in the language the app launched in.
    ///
    ///     @Environment(\.locale) private var locale
    ///     LinkRow(LocalizedStringResource("Language", comment: "[settings] …").string(in: locale)) { … }
    func string(in locale: Locale) -> String {
        var resource = self
        resource.locale = locale
        return String(localized: resource)
    }
}
