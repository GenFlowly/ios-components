import Foundation

/// A plural form, as String Catalogs name them.
public enum PluralCategory: String, CaseIterable, Sendable {
    case zero, one, two, few, many, other
}

/// The plural forms of the nine languages, from the Unicode CLDR rules for whole numbers. A String Catalog string that
/// varies by plural needs every form `categories(for:)` gives, in every language: Arabic six, Chinese and Japanese
/// one. Use it in a translation check; the catalog itself picks the form at run time.
public enum PluralRules {
    /// The forms a language's translations need, in the catalog's order. A language outside the nine gets English's.
    public static func categories(for language: String) -> [PluralCategory] {
        switch family(of: language) {
        case .other: [.other]
        case .oneOther, .zeroOrOneOther: [.one, .other]
        case .oneManyOther, .zeroOrOneManyOther: [.one, .many, .other]
        case .arabic: [.zero, .one, .two, .few, .many, .other]
        }
    }

    /// The form a count takes in a language. Negative counts take the form of their size.
    public static func category(of count: Int, in language: String) -> PluralCategory {
        let n = count.magnitude
        let isMillions = n != 0 && n % 1_000_000 == 0
        switch family(of: language) {
        case .other:
            return .other
        case .oneOther:
            return n == 1 ? .one : .other
        case .zeroOrOneOther:
            return n <= 1 ? .one : .other
        case .oneManyOther:
            return n == 1 ? .one : isMillions ? .many : .other
        case .zeroOrOneManyOther:
            return n <= 1 ? .one : isMillions ? .many : .other
        case .arabic:
            switch (n, n % 100) {
            case (0, _): return .zero
            case (1, _): return .one
            case (2, _): return .two
            case (_, 3...10): return .few
            case (_, 11...99): return .many
            default: return .other
            }
        }
    }

    /// Languages that share a rule.
    private enum Family {
        /// Chinese, Japanese: one form.
        case other
        /// English: 1 is one.
        case oneOther
        /// Hindi, Bengali: 0 and 1 are one.
        case zeroOrOneOther
        /// Spanish: 1 is one, whole millions are many.
        case oneManyOther
        /// French, Portuguese: 0 and 1 are one, whole millions are many.
        case zeroOrOneManyOther
        /// Arabic: zero, one, two, few (3–10), many (11–99), other, by the last two digits.
        case arabic
    }

    private static func family(of language: String) -> Family {
        switch Locale.Language(identifier: language).languageCode?.identifier {
        case "zh", "ja": .other
        case "hi", "bn": .zeroOrOneOther
        case "es": .oneManyOther
        case "fr", "pt": .zeroOrOneManyOther
        case "ar": .arabic
        default: .oneOther
        }
    }
}
