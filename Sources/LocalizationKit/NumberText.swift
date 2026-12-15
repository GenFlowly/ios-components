import Foundation

/// Numbers as text in the app's language: in words ("five minutes"), grouped ("1,234,567"; "12,34,567" in Hindi), or
/// short ("1.7M", "170万"). Pass the locale the text around it is in, such as `LanguageChoice.locale`.
public enum NumberText {
    /// Languages whose spelled-out numbers the system gets wrong. Apple's Bengali rules give lunar days ("শুক্ল
    /// পঞ্চমী", the fifth day of the bright fortnight) for 5; these get digits instead.
    static let unreliableSpellOut: Set<String> = ["bn"]

    /// The number in words ("twenty-one", "veintiuno"), or in the language's digits where the system can't spell it.
    public static func spelled(_ number: Int, locale: Locale) -> String {
        guard let language = locale.language.languageCode?.identifier, !unreliableSpellOut.contains(language) else {
            return grouped(number, locale: locale)
        }
        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        formatter.locale = locale
        return formatter.string(from: NSNumber(value: number)) ?? grouped(number, locale: locale)
    }

    /// The number in words with a capital first letter, for the start of a sentence ("Twenty-one").
    public static func spelledAtSentenceStart(_ number: Int, locale: Locale) -> String {
        let words = spelled(number, locale: locale)
        return words.prefix(1).uppercased(with: locale) + words.dropFirst()
    }

    /// The number with the language's digit grouping ("1,234,567", "1.234.567", "12,34,567").
    public static func grouped(_ number: Int, locale: Locale) -> String {
        number.formatted(.number.locale(locale))
    }

    /// The number shortened for tight space ("1.7M", "1,7 M", "170万", "17 लाख"); under a thousand, in full.
    public static func compact(_ number: Int, locale: Locale) -> String {
        number.formatted(.number.notation(.compactName).locale(locale))
    }
}
