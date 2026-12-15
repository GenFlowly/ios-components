import Foundation
import Testing
@testable import LocalizationKit

/// LocalizationKit's String Catalog: every string the code uses, with a comment, in all nine languages, and the built
/// bundle answering in each.
@Suite("LocalizationKit translations")
struct TranslationTests {
    static let languages = ["en", "zh-Hans", "hi", "es", "bn", "fr", "ar", "pt-BR", "ja"]
    static let module = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Sources/LocalizationKit")

    struct Catalog: Decodable {
        let sourceLanguage: String
        let strings: [String: Entry]
    }

    struct Entry: Decodable {
        let comment: String?
        let localizations: [String: Localization]?
    }

    struct Localization: Decodable {
        let stringUnit: Unit
    }

    struct Unit: Decodable {
        let state: String
        let value: String
    }

    static func catalog() throws -> Catalog {
        try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: module.appending(path: "Resources/Localizable.xcstrings")))
    }

    static func placeholders(_ text: String) -> [String] {
        let regex = /%(?:\d+\$)?(lld|ld|d|@|f|lf)/
        return text.matches(of: regex).map { String($0.output.1) }.sorted()
    }

    @Test func everyStringHasACommentAndEveryLanguageTranslated() throws {
        let catalog = try Self.catalog()
        #expect(catalog.sourceLanguage == "en")
        #expect(!catalog.strings.isEmpty)
        for (key, entry) in catalog.strings {
            #expect((entry.comment ?? "").count > 20, "\(key) needs a comment saying where it appears and how long it may be")
            let localizations = entry.localizations ?? [:]
            #expect(Set(localizations.keys) == Set(Self.languages), "\(key): \(localizations.keys.sorted())")
            for (language, localization) in localizations {
                #expect(localization.stringUnit.state == "translated", "\(key) in \(language)")
                #expect(!localization.stringUnit.value.isEmpty, "\(key) in \(language)")
                #expect(Self.placeholders(localization.stringUnit.value) == Self.placeholders(key), "\(key) in \(language)")
            }
        }
    }

    @Test func theCatalogHoldsEveryStringTheCodeUses() throws {
        let keys = try Self.catalog().strings.keys
        let literal = /Text\("((?:[^"\\]|\\.)*)", bundle: \.module/
        let files = try FileManager.default.contentsOfDirectory(at: Self.module, includingPropertiesForKeys: nil).filter { $0.pathExtension == "swift" }
        var used: Set<String> = []
        for file in files {
            for match in try String(contentsOf: file, encoding: .utf8).matches(of: literal) {
                let pattern = String(match.output.1)
                    .replacing(/\\\([^)]*\)/, with: "%@")
                    .replacing("\\\"", with: "\"")
                #expect(keys.contains(pattern), "\(file.lastPathComponent): \"\(pattern)\" is missing from the String Catalog")
                used.insert(pattern)
            }
        }
        #expect(used == Set(keys), "every catalog string is used")
    }

    @Test(arguments: languages)
    func theBuiltBundleAnswersInEachLanguage(_ language: String) throws {
        let path = try #require(Bundle.module.path(forResource: language, ofType: "lproj"), "no \(language).lproj in the bundle")
        let bundle = try #require(Bundle(path: path))
        for (key, entry) in try Self.catalog().strings {
            let expected = try #require(entry.localizations?[language]).stringUnit.value
            #expect(bundle.localizedString(forKey: key, value: "missing", table: nil) == expected, "\(key) in \(language)")
        }
    }

    /// The in-app locale of each language (on a US device, so Portuguese reads "pt_US") finds that language's text.
    @Test(arguments: languages)
    func aResourceAnswersInTheInAppLanguage(_ language: String) throws {
        let expected = try #require(Self.catalog().strings["System"]?.localizations?[language]).stringUnit.value
        let resource = LocalizedStringResource("System", bundle: .atURL(Bundle.module.bundleURL))
        #expect(resource.string(in: .inAppLanguage(language, from: Locale(identifier: "en_US"))) == expected)
    }
}
