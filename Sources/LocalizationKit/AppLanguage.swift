import Foundation
import SwiftUI

/// A language an app ships, named in itself ("Español", "日本語"), so a person finds their own without reading
/// another.
public struct AppLanguage: Identifiable, Hashable, Sendable {
    /// The `.lproj` code: "en", "zh-Hans", "pt-BR".
    public let code: String
    /// The language's own name for itself, capitalised as it does.
    public let name: String

    public var id: String { code }

    public init(code: String) {
        self.code = code
        name = Self.name(of: code)
    }

    /// The nine languages every GenFlowly app ships, in the order a list shows them: by name, as English sorts
    /// them, so the order is the same on every device.
    public static let all: [AppLanguage] = {
        let english = Locale(identifier: "en")
        return ["en", "zh-Hans", "hi", "es", "bn", "fr", "ar", "pt-BR", "ja"]
            .map(AppLanguage.init(code:))
            .sorted { $0.name.compare($1.name, locale: english) == .orderedAscending }
    }()

    /// "Español", "Português (Brasil)", "中文（简体）": a language's own name for itself.
    public static func name(of code: String) -> String {
        let locale = Locale(identifier: code)
        let raw = locale.localizedString(forIdentifier: code) ?? code
        return raw.prefix(1).uppercased(with: locale) + raw.dropFirst()
    }

    /// Right to left for Arabic, left to right for the others.
    public var layoutDirection: LayoutDirection {
        Locale.Language(identifier: code).characterDirection == .rightToLeft ? .rightToLeft : .leftToRight
    }

    /// The language in `languages` an identifier like "es-ES" or "zh-Hans-CN" means: the exact code first, then
    /// one with the same language and script, then one with the same language. nil when none matches.
    public static func match(_ identifier: String, in languages: [AppLanguage] = all) -> AppLanguage? {
        if let exact = languages.first(where: { $0.code == identifier }) {
            return exact
        }
        let wanted = Locale.Language(identifier: identifier)
        let sameLanguage = languages.filter { Locale.Language(identifier: $0.code).languageCode == wanted.languageCode }
        if let script = wanted.script, let sameScript = sameLanguage.first(where: { Locale.Language(identifier: $0.code).script == script }) {
            return sameScript
        }
        return sameLanguage.first
    }

    /// The language iOS picks when nobody chose one: the first of the device's languages that `languages` has, else
    /// English (else the first in the list).
    public static func systemChoice(in languages: [AppLanguage] = all, deviceLanguages: [String]) -> AppLanguage {
        let code = Bundle.preferredLocalizations(from: languages.map(\.code), forPreferences: deviceLanguages).first
        return languages.first { $0.code == code } ?? languages.first { $0.code == "en" } ?? languages[0]
    }

    /// The device's own language list. An app's own `AppleLanguages` (written by its language choice, or by iOS
    /// Settings › Apps › the app › Language) overrides `Locale.preferredLanguages`, so this reads the global domain
    /// instead; a `-AppleLanguages` launch argument (UI tests) stands in for the device's.
    public static var deviceLanguages: [String] {
        deviceLanguages(in: .standard)
    }

    static func deviceLanguages(in defaults: UserDefaults) -> [String] {
        for domain in [defaults.volatileDomain(forName: UserDefaults.argumentDomain),
                       defaults.persistentDomain(forName: UserDefaults.globalDomain) ?? [:]] {
            if let languages = domain["AppleLanguages"] as? [String], !languages.isEmpty {
                return languages
            }
        }
        return Locale.preferredLanguages
    }
}

public extension Locale {
    /// The current locale with its language swapped, so dates and numbers read in the app's language but keep the
    /// device's region, calendar and clock.
    static func inAppLanguage(_ code: String, from base: Locale = .current) -> Locale {
        var components = Locale.Components(locale: base)
        let language = Locale.Language.Components(identifier: code)
        components.languageComponents.languageCode = language.languageCode
        components.languageComponents.script = language.script
        return Locale(components: components)
    }
}
