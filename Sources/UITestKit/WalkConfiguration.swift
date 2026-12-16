import Foundation

/// One way the audit walk shows every screen: an appearance, a text size and a language, or Xcode's bounded-string
/// pseudolanguage, which wraps every localized string in `[# … #]` so text that skipped the String Catalog stands out.
public struct WalkConfiguration: Sendable, Hashable, CustomStringConvertible {
    public enum Appearance: String, Sendable { case light, dark }

    public let appearance: Appearance
    public let largestText: Bool
    public let language: String
    public let boundedStrings: Bool

    public init(appearance: Appearance = .light, largestText: Bool = false, language: String = "en", boundedStrings: Bool = false) {
        self.appearance = appearance
        self.largestText = largestText
        self.language = language
        self.boundedStrings = boundedStrings
    }

    /// A name for screenshots and failure messages, such as `dark`, `ar` or `light-largest-text`.
    public var description: String {
        if boundedStrings { return "bounded-strings" }
        var parts = [language == "en" ? appearance.rawValue : language]
        if language != "en", appearance == .dark { parts.append("dark") }
        if largestText { parts.append("largest-text") }
        return parts.joined(separator: "-")
    }

    /// What the app is launched with. The appearance is set on the device instead, so apps need no flag for it.
    public var launchArguments: [String] {
        var arguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", Self.locale(for: language)]
        if largestText {
            arguments += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]
        }
        if boundedStrings {
            arguments += ["-NSSurroundLocalizedStrings", "YES"]
        }
        return arguments
    }

    static func locale(for language: String) -> String {
        switch language {
        case "en": "en_US"
        case "zh-Hans": "zh_CN"
        case "pt-BR": "pt_BR"
        case "hi", "bn": "\(language)_IN"
        case "es": "es_ES"
        case "fr": "fr_FR"
        case "ar": "ar_SA"
        case "ja": "ja_JP"
        default: language.replacingOccurrences(of: "-", with: "_")
        }
    }
}

public enum WalkMatrix {
    /// The nine languages every app ships, English first.
    public static let languages = ["en", "zh-Hans", "hi", "es", "bn", "fr", "ar", "pt-BR", "ja"]

    /// Light, dark and the largest text size in English; then each other language in light; then the bounded-string
    /// pseudolanguage.
    ///
    /// Two settings narrow it, from xcodebuild as `TEST_RUNNER_…`:
    /// - `WALK_ONLY=hi,ar` runs the named configurations, while fixing a finding. A name that isn't a configuration
    ///   stops the walk, so a typo can't skip one.
    /// - `WALK_PART=1/2` runs the first of two equal parts, so CI can split the walk across jobs; the parts together
    ///   are the whole walk.
    public static func standard(
        languages: [String] = languages,
        only: String? = ProcessInfo.processInfo.environment["WALK_ONLY"],
        part: String? = ProcessInfo.processInfo.environment["WALK_PART"]
    ) -> [WalkConfiguration] {
        var walk = everything(languages: languages)
        if let only, !only.isEmpty {
            let unknown = unknownNames(in: only, languages: languages)
            precondition(unknown.isEmpty, "WALK_ONLY names \(unknown), which aren't configurations: \(walk.map(\.description))")
            let wanted = Set(names(in: only))
            walk = walk.filter { wanted.contains($0.description) }
        }
        if let part, !part.isEmpty {
            guard let (index, count) = parsePart(part) else {
                preconditionFailure("WALK_PART is \"\(part)\"; it takes the form 1/2")
            }
            walk = slice(walk, part: index, of: count)
        }
        return walk
    }

    /// "2/3" as (2, 3); nil unless 1 ≤ part ≤ count.
    static func parsePart(_ text: String) -> (Int, Int)? {
        let numbers = text.split(separator: "/").map { Int($0.trimmingCharacters(in: .whitespaces)) }
        guard numbers.count == 2, let part = numbers[0], let count = numbers[1], count > 0, (1...count).contains(part) else {
            return nil
        }
        return (part, count)
    }

    /// The `part`th of `count` runs of consecutive configurations, as equal in size as they can be.
    static func slice(_ walk: [WalkConfiguration], part: Int, of count: Int) -> [WalkConfiguration] {
        let start = walk.count * (part - 1) / count
        let end = walk.count * part / count
        return Array(walk[start..<end])
    }

    /// The names in a `WALK_ONLY` list that aren't configurations of the walk.
    static func unknownNames(in only: String, languages: [String] = languages) -> [String] {
        let known = Set(everything(languages: languages).map(\.description))
        return names(in: only).filter { !known.contains($0) }
    }

    private static func names(in only: String) -> [String] {
        only.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }

    static func everything(languages: [String]) -> [WalkConfiguration] {
        var configurations = [
            WalkConfiguration(appearance: .light),
            WalkConfiguration(appearance: .dark),
            WalkConfiguration(appearance: .light, largestText: true),
        ]
        configurations += languages.filter { $0 != "en" }.map { WalkConfiguration(language: $0) }
        configurations.append(WalkConfiguration(boundedStrings: true))
        return configurations
    }
}
