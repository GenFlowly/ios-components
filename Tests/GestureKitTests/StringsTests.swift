import Foundation
import Testing
@testable import GestureKit

@Suite("GestureKit's text")
struct StringsTests {
    static let languages = ["en", "zh-Hans", "hi", "es", "bn", "fr", "ar", "pt-BR", "ja"]
    static let keys = ["gesture.back", "gesture.menu", "gesture.delete", "gesture.next", "gesture.previous", "gesture.position %lld %lld"]

    private func bundle(_ language: String) throws -> Bundle {
        let path = try #require(Bundle.module.path(forResource: language, ofType: "lproj"), "no \(language).lproj")
        return try #require(Bundle(path: path))
    }

    @Test func theCatalogHasExactlyTheNineLanguages() {
        let found = Set(Bundle.module.localizations).subtracting(["Base"])
        #expect(found == Set(Self.languages))
    }

    @Test(arguments: languages)
    func everyStringIsTranslated(_ language: String) throws {
        let bundle = try bundle(language)
        for key in Self.keys {
            let value = bundle.localizedString(forKey: key, value: "MISSING", table: "Localizable")
            #expect(value != "MISSING" && value != key, "\(language): \(key)")
        }
    }

    @Test(arguments: languages)
    func thePositionNamesBothNumbers(_ language: String) throws {
        let format = try bundle(language).localizedString(forKey: "gesture.position %lld %lld", value: nil, table: "Localizable")
        let text = String(format: format, locale: Locale(identifier: "en"), 7, 9)
        #expect(text.contains("7") && text.contains("9"), "\(language): \(text)")
        #expect(text.firstIndex(of: "7") != nil)
    }

    @Test func englishReadsNaturally() {
        #expect(Strings.positionText(2, of: 3) == "2 of 3")
    }
}
