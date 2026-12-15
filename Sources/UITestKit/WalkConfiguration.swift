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
    /// pseudolanguage. Set `WALK_ONLY` (from xcodebuild, `TEST_RUNNER_WALK_ONLY=hi,ar`) to run some of them while
    /// fixing a finding; CI never sets it.
    public static func standard(
        languages: [String] = languages,
        only: String? = ProcessInfo.processInfo.environment["WALK_ONLY"]
    ) -> [WalkConfiguration] {
        let all = everything(languages: languages)
        guard let only, !only.isEmpty else { return all }
        let wanted = Set(only.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) })
        return all.filter { wanted.contains($0.description) }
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
