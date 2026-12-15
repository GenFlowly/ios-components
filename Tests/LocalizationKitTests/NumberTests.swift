import Foundation
import Testing
@testable import LocalizationKit

@Suite("Plural rules")
struct PluralRulesTests {
    @Test(arguments: [
        ("en", [PluralCategory.one, .other]),
        ("zh-Hans", [.other]),
        ("ja", [.other]),
        ("hi", [.one, .other]),
        ("bn", [.one, .other]),
        ("es", [.one, .many, .other]),
        ("fr", [.one, .many, .other]),
        ("pt-BR", [.one, .many, .other]),
        ("ar", [.zero, .one, .two, .few, .many, .other]),
        ("de", [.one, .other]),
    ])
    func eachLanguageNeedsItsForms(language: String, forms: [PluralCategory]) {
        #expect(PluralRules.categories(for: language) == forms)
    }

    @Test func english() {
        #expect([0, 1, 2, 11, -1].map { PluralRules.category(of: $0, in: "en") } == [.other, .one, .other, .other, .one])
    }

    @Test func chineseAndJapaneseHaveOneForm() {
        for count in [0, 1, 2, 1_000_000] {
            #expect(PluralRules.category(of: count, in: "zh-Hans") == .other)
            #expect(PluralRules.category(of: count, in: "ja") == .other)
        }
    }

    @Test func hindiAndBengaliCountZeroAsOne() {
        for language in ["hi", "bn"] {
            #expect([0, 1, 2, 5].map { PluralRules.category(of: $0, in: language) } == [.one, .one, .other, .other], "\(language)")
        }
    }

    @Test func spanishHasManyForWholeMillions() {
        #expect([0, 1, 2, 1_000_000, 2_000_000, 1_500_000].map { PluralRules.category(of: $0, in: "es") } == [.other, .one, .other, .many, .many, .other])
    }

    @Test func frenchAndPortugueseCountZeroAsOneAndHaveMany() {
        for language in ["fr", "pt-BR"] {
            #expect([0, 1, 2, 1_000_000, 1_000_001].map { PluralRules.category(of: $0, in: language) } == [.one, .one, .other, .many, .other], "\(language)")
        }
    }

    @Test func arabicUsesAllSixFormsByTheLastTwoDigits() {
        let cases: [(Int, PluralCategory)] = [
            (0, .zero), (1, .one), (2, .two), (3, .few), (10, .few), (11, .many), (99, .many),
            (100, .other), (102, .other), (103, .few), (111, .many), (1000, .other), (-3, .few),
        ]
        for (count, form) in cases {
            #expect(PluralRules.category(of: count, in: "ar") == form, "\(count)")
        }
    }

    @Test func everyFormALanguageUsesIsOneItsTranslationsNeed() {
        for language in ["en", "zh-Hans", "hi", "es", "bn", "fr", "ar", "pt-BR", "ja"] {
            let used = Set([0, 1, 2, 3, 11, 100, 1_000_000].map { PluralRules.category(of: $0, in: language) })
            #expect(used == Set(PluralRules.categories(for: language)), "\(language)")
        }
    }
}

@Suite("Number text")
struct NumberTextTests {
    @Test func spellsNumbersInTheLanguage() {
        #expect(NumberText.spelled(21, locale: Locale(identifier: "en")) == "twenty-one")
        #expect(NumberText.spelled(21, locale: Locale(identifier: "es")) == "veintiuno")
        #expect(NumberText.spelled(5, locale: Locale(identifier: "fr")) == "cinq")
        #expect(NumberText.spelled(3, locale: Locale(identifier: "ja")) == "三")
    }

    @Test func bengaliGetsDigitsNotLunarDays() {
        let bengali = Locale(identifier: "bn")
        #expect(NumberText.spelled(5, locale: bengali) == NumberText.grouped(5, locale: bengali))
        #expect(!NumberText.spelled(5, locale: bengali).contains("পঞ্চমী"))
    }

    @Test func capitalisesForTheStartOfASentence() {
        #expect(NumberText.spelledAtSentenceStart(3, locale: Locale(identifier: "en")) == "Three")
        #expect(NumberText.spelledAtSentenceStart(1, locale: Locale(identifier: "es")) == "Uno")
    }

    @Test func groupsDigitsTheLanguagesWay() {
        #expect(NumberText.grouped(1_234_567, locale: Locale(identifier: "en_US")) == "1,234,567")
        #expect(NumberText.grouped(1_234_567, locale: Locale(identifier: "es_ES")) == "1.234.567")
        #expect(NumberText.grouped(1_234_567, locale: Locale(identifier: "hi_IN")) == "12,34,567")
    }

    @Test func shortensLargeNumbers() {
        #expect(NumberText.compact(1_700_000, locale: Locale(identifier: "en_US")) == "1.7M")
        #expect(NumberText.compact(1_700_000, locale: Locale(identifier: "ja_JP")) == "170万")
        #expect(NumberText.compact(950, locale: Locale(identifier: "en_US")) == "950")
    }
}
