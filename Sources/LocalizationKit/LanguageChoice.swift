import Foundation
import Observation
import SwiftUI

/// The language a person chose for the app, or nil for System (follow the device). The choice is kept as iOS's own
/// `AppleLanguages` key, the one iOS Settings › Apps › the app › Language writes too, so the two places always
/// agree and the next launch starts in it by itself.
///
/// iOS reads `AppleLanguages` once, at launch, so for the running app set the root view's environment from this:
///
///     .environment(\.locale, choice.locale)
///     .environment(\.layoutDirection, choice.layoutDirection)
@MainActor
@Observable
public final class LanguageChoice {
    /// iOS's key for an app's languages.
    public static let appleLanguagesKey = "AppleLanguages"

    /// The languages offered.
    public let languages: [AppLanguage]
    private let defaults: UserDefaults
    private let domain: String
    private let deviceLanguages: @Sendable () -> [String]

    /// The chosen language's code, or nil for System. Setting it saves it.
    public var code: String? {
        didSet { save() }
    }

    /// - Parameters:
    ///   - defaults: Where the choice is kept.
    ///   - domain: The persistent domain `defaults` writes to: the app's bundle identifier for `.standard`, the suite
    ///     name for a suite. The choice is read from it alone, so a `-AppleLanguages` launch argument doesn't count
    ///     as a choice.
    ///   - languages: The languages offered.
    ///   - deviceLanguages: The device's own language list, for System.
    public init(
        defaults: UserDefaults = .standard,
        domain: String = Bundle.main.bundleIdentifier ?? "",
        languages: [AppLanguage] = AppLanguage.all,
        deviceLanguages: @escaping @Sendable () -> [String] = { AppLanguage.deviceLanguages }
    ) {
        self.defaults = defaults
        self.domain = domain
        self.languages = languages
        self.deviceLanguages = deviceLanguages
        // The backing store, not the property: @Observable runs didSet even in init, which would write the store back.
        _code = Self.stored(in: defaults, domain: domain, languages: languages)
    }

    /// What System gives: the language iOS picks from the device's languages.
    public var systemLanguage: AppLanguage {
        AppLanguage.systemChoice(in: languages, deviceLanguages: deviceLanguages())
    }

    /// The language the app's text is in: the choice, else what System gives.
    public var inUse: AppLanguage {
        languages.first { $0.code == code } ?? systemLanguage
    }

    /// For SwiftUI's `\.locale`: the language in use, with the device's region, calendar and clock.
    public var locale: Locale { .inAppLanguage(inUse.code) }

    /// For SwiftUI's `\.layoutDirection`: right to left for Arabic.
    public var layoutDirection: LayoutDirection { inUse.layoutDirection }

    /// The first stored `AppleLanguages` entry as one of `languages` ("es-ES" from iOS Settings reads as "es"); nil
    /// when nothing is stored or none matches.
    static func stored(in defaults: UserDefaults, domain: String, languages: [AppLanguage]) -> String? {
        guard let stored = defaults.persistentDomain(forName: domain)?[appleLanguagesKey] as? [String],
              let first = stored.first else { return nil }
        return AppLanguage.match(first, in: languages)?.code
    }

    private func save() {
        if let code {
            defaults.set([code], forKey: Self.appleLanguagesKey)
        } else {
            defaults.removeObject(forKey: Self.appleLanguagesKey)
        }
    }
}
