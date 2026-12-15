import Foundation
import SwiftUI
import Testing
@testable import LocalizationKit

@Suite("Languages")
struct AppLanguageTests {
    @Test func offersExactlyTheNineLanguages() {
        #expect(Set(AppLanguage.all.map(\.code)) == ["en", "zh-Hans", "hi", "es", "bn", "fr", "ar", "pt-BR", "ja"])
        #expect(AppLanguage.all.count == 9)
    }

    @Test func eachIsNamedInItself() {
        let names = Dictionary(uniqueKeysWithValues: AppLanguage.all.map { ($0.code, $0.name) })
        #expect(names["en"] == "English")
        #expect(names["es"] == "Español")
        #expect(names["fr"] == "Français")
        #expect(names["pt-BR"] == "Português (Brasil)")
        #expect(names["ja"] == "日本語")
        #expect(names["ar"] == "العربية")
        #expect(names["hi"] == "हिन्दी")
        #expect(names["bn"] == "বাংলা")
        #expect(names["zh-Hans"]?.hasPrefix("简体中文") == true || names["zh-Hans"]?.hasPrefix("中文") == true)
        #expect(AppLanguage(code: "es").id == "es")
    }

    @Test func theListIsSortedByNameTheSameWayEverywhere() {
        let english = Locale(identifier: "en")
        let names = AppLanguage.all.map(\.name)
        #expect(names == names.sorted { $0.compare($1, locale: english) == .orderedAscending })
        #expect(names.first == "English")
    }

    @Test func onlyArabicRunsRightToLeft() {
        for language in AppLanguage.all {
            #expect((language.layoutDirection == .rightToLeft) == (language.code == "ar"), "\(language.code)")
        }
    }

    @Test(arguments: [
        ("es", "es"), ("es-ES", "es"), ("es-419", "es"), ("pt-PT", "pt-BR"), ("pt-BR", "pt-BR"),
        ("zh-Hans-CN", "zh-Hans"), ("zh-Hant-TW", "zh-Hans"), ("zh", "zh-Hans"), ("ar-EG", "ar"), ("en-GB", "en"),
    ])
    func identifiersMatchTheLanguageTheyMean(identifier: String, code: String) {
        #expect(AppLanguage.match(identifier)?.code == code)
    }

    @Test func aLanguageNotOfferedMatchesNothing() {
        #expect(AppLanguage.match("de-DE") == nil)
        #expect(AppLanguage.match("es", in: [AppLanguage(code: "en")]) == nil)
    }

    @Test func theScriptDecidesBetweenTwoOfTheSameLanguage() {
        let both = [AppLanguage(code: "zh-Hant"), AppLanguage(code: "zh-Hans")]
        #expect(AppLanguage.match("zh-Hans-SG", in: both)?.code == "zh-Hans")
        #expect(AppLanguage.match("zh-Hant-HK", in: both)?.code == "zh-Hant")
    }

    @Test func systemTakesTheFirstDeviceLanguageOffered() {
        #expect(AppLanguage.systemChoice(deviceLanguages: ["de-DE", "fr-FR", "en-US"]).code == "fr")
        #expect(AppLanguage.systemChoice(deviceLanguages: ["ja-JP"]).code == "ja")
        #expect(AppLanguage.systemChoice(deviceLanguages: ["de-DE"]).code == "en")
        #expect(AppLanguage.systemChoice(in: [AppLanguage(code: "ja")], deviceLanguages: ["de-DE"]).code == "ja")
    }

    @Test func theDeviceLanguagesAreNeverEmpty() {
        #expect(!AppLanguage.deviceLanguages.isEmpty)
        #expect(!AppLanguage.deviceLanguages(in: UserDefaults(suiteName: "LocalizationKitTests.device")!).isEmpty)
    }

    @Test func theInAppLocaleSwapsOnlyTheLanguage() {
        let base = Locale(identifier: "en_GB")
        let arabic = Locale.inAppLanguage("ar", from: base)
        #expect(arabic.language.languageCode == "ar")
        #expect(arabic.region == "GB")
        let chinese = Locale.inAppLanguage("zh-Hans", from: base)
        #expect(chinese.language.script == "Hans")
        #expect(chinese.region == "GB")
        #expect(Locale.inAppLanguage("pt-BR").language.languageCode == "pt")
    }
}

@MainActor
@Suite("Language choice")
struct LanguageChoiceTests {
    private func fresh(_ name: String = #function) -> (UserDefaults, String) {
        let suite = "LocalizationKitTests.\(name)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return (defaults, suite)
    }

    @Test func nothingStoredIsSystem() {
        let (defaults, suite) = fresh()
        let choice = LanguageChoice(defaults: defaults, domain: suite) { ["fr-FR"] }
        #expect(choice.code == nil)
        #expect(choice.systemLanguage.code == "fr")
        #expect(choice.inUse.code == "fr")
        #expect(choice.locale.language.languageCode == "fr")
        #expect(choice.layoutDirection == .leftToRight)
    }

    @Test func aChoiceIsKeptAsAppleLanguagesAndReadBackNextLaunch() {
        let (defaults, suite) = fresh()
        let choice = LanguageChoice(defaults: defaults, domain: suite) { ["en-US"] }
        choice.code = "ar"
        #expect(defaults.persistentDomain(forName: suite)?["AppleLanguages"] as? [String] == ["ar"])
        #expect(choice.inUse.code == "ar")
        #expect(choice.layoutDirection == .rightToLeft)
        let relaunched = LanguageChoice(defaults: defaults, domain: suite) { ["en-US"] }
        #expect(relaunched.code == "ar")
    }

    @Test func choosingSystemAgainRemovesTheKey() {
        let (defaults, suite) = fresh()
        let choice = LanguageChoice(defaults: defaults, domain: suite) { ["ja-JP"] }
        choice.code = "es"
        choice.code = nil
        #expect(defaults.persistentDomain(forName: suite)?["AppleLanguages"] == nil)
        #expect(choice.inUse.code == "ja")
    }

    @Test func iOSSettingsRegionalCodesReadAsTheLanguage() {
        let (defaults, suite) = fresh()
        defaults.set(["es-ES"], forKey: LanguageChoice.appleLanguagesKey)
        #expect(LanguageChoice(defaults: defaults, domain: suite) { [] }.code == "es")
        defaults.set(["de-DE"], forKey: LanguageChoice.appleLanguagesKey)
        #expect(LanguageChoice(defaults: defaults, domain: suite) { [] }.code == nil)
        defaults.set([String](), forKey: LanguageChoice.appleLanguagesKey)
        #expect(LanguageChoice(defaults: defaults, domain: suite) { [] }.code == nil)
    }

    @Test func readingAChoiceDoesNotWriteItBack() {
        let (defaults, suite) = fresh()
        defaults.set(["pt-PT"], forKey: LanguageChoice.appleLanguagesKey)
        let choice = LanguageChoice(defaults: defaults, domain: suite) { [] }
        #expect(choice.code == "pt-BR")
        #expect(defaults.persistentDomain(forName: suite)?["AppleLanguages"] as? [String] == ["pt-PT"])
    }

    @Test func theDefaultsAreTheAppsOwn() {
        let choice = LanguageChoice()
        #expect(choice.languages == AppLanguage.all)
        #expect(AppLanguage.all.contains(choice.inUse))
    }
}
