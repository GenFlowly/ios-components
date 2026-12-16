import CoreGraphics
import Foundation

/// One finding from Apple's accessibility audit, reduced to what the filters need, so the rules can be unit tested.
public struct AuditFinding: Sendable, Equatable {
    public enum Kind: String, Sendable {
        case contrast, elementDetection, hitRegion, sufficientElementDescription
        case dynamicType, textClipped, trait, other
    }

    public let kind: Kind
    public let frame: CGRect
    public let hasElement: Bool
    public let label: String
    public let identifier: String
    public let summary: String
    public let detail: String

    public init(kind: Kind, frame: CGRect, hasElement: Bool = true, label: String = "", identifier: String = "", summary: String = "", detail: String = "") {
        self.kind = kind
        self.frame = frame
        self.hasElement = hasElement
        self.label = label
        self.identifier = identifier
        self.summary = summary
        self.detail = detail
    }

    public var description: String {
        let element = hasElement ? "'\(identifier)' '\(label)' \(frame)" : "no element"
        return "\(kind.rawValue): \(summary) | \(detail) — \(element)"
    }
}

/// Where the system draws over the app when the audit runs.
public struct AuditScene: Sendable, Equatable {
    public let window: CGRect
    public let tabBar: CGRect
    public let navigationBar: CGRect
    public let keyboard: CGRect

    public init(window: CGRect, tabBar: CGRect = .zero, navigationBar: CGRect = .zero, keyboard: CGRect = .zero) {
        self.window = window
        self.tabBar = tabBar
        self.navigationBar = navigationBar
        self.keyboard = keyboard
    }
}

/// The findings the walk sets aside because the system owns them, not the app. Everything else is reported.
public enum AuditFilter {
    /// iOS 26 fades scrolling content for about this far beyond each bar (the scroll edge effect).
    static let scrollEdgeFade: CGFloat = 44 // values: the system's scroll edge effect, not a look
    /// The status bar strip at the top of the window.
    static let statusStrip: CGFloat = 64 // values: the system status bar, not a look

    /// - Parameter language: The walk's language ("hi"), for findings the audit can't tie to an element.
    public static func isSystemOwned(_ finding: AuditFinding, in scene: AuditScene, language: String = "en") -> Bool {
        let frame = finding.frame
        if finding.kind == .contrast, frame != .zero {
            // Contrast comes from screen pixels, so it can't be read for text that is partly hidden: outside the
            // window, under the status bar, behind the keyboard, or under a bar's scroll-edge fade. Such text can
            // always be scrolled into full view.
            let status = CGRect(x: scene.window.minX, y: scene.window.minY, width: scene.window.width, height: statusStrip)
            if !scene.window.contains(frame) || frame.intersects(status) { return true }
            if scene.keyboard != .zero, frame.intersects(scene.keyboard) { return true }
            if scene.tabBar != .zero, frame.intersects(scene.tabBar.insetBy(dx: 0, dy: -scrollEdgeFade)) { return true }
            if scene.navigationBar != .zero {
                let bar = scene.navigationBar
                if frame.intersects(CGRect(x: bar.minX, y: bar.minY, width: bar.width, height: bar.height + scrollEdgeFade)) { return true }
            }
        }
        // Contrast the audit reads from pixels it can't tie to any element: text in a system fade (under a tab bar, or
        // the soft edge iOS 26 draws at the bottom of a scroll view) or partly off screen, such as the Build row half
        // under the tab bar at the largest text size, or a row's last line cut by the bottom edge. Text that really
        // fails contrast is an element, and is reported with it.
        if finding.kind == .contrast, !finding.hasElement { return true }
        // The same faded text under a tab bar, reported as undetected.
        if finding.kind == .elementDetection, !finding.hasElement, scene.tabBar != .zero { return true }
        // System bar buttons keep a fixed size and offer the Large Content Viewer instead.
        if finding.kind == .dynamicType, scene.navigationBar != .zero, scene.navigationBar.contains(frame) { return true }
        // The system keyboard and its prediction bar.
        if finding.detail.contains("TUIPrediction") || finding.detail.contains("UIKeyboard") { return true }
        if scene.keyboard != .zero, scene.keyboard.contains(frame) { return true }
        if isTallScriptMisread(finding, language: language) { return true }
        if isJapaneseWrapMisread(finding, language: language) { return true }
        return false
    }

    /// "May be clipped at larger Dynamic Type sizes" on Japanese text that wraps. The audit predicts it from the text
    /// at the walk's size, yet at the largest sizes the text wraps onto more lines with nothing cut: the language
    /// list's "日本語（iPhoneの設定）", the gallery's long chip and a long toast, checked on screen (2026-12-15). Text
    /// clipped at the walk's own size is still reported.
    public static func isJapaneseWrapMisread(_ finding: AuditFinding, language: String) -> Bool {
        finding.kind == .textClipped && language == "ja" && finding.detail.contains("larger Dynamic Type sizes")
    }

    /// Devanagari (Hindi) and Bengali.
    static let tallScripts: ClosedRange<UInt32> = 0x0900...0x09FF
    static let tallScriptLanguages: Set<String> = ["hi", "bn"]

    /// Findings the audit reads from how Devanagari and Bengali glyphs sit in their pixels, not from the app:
    /// - "Text clipped" on such text. Vowel signs that rise above the line box, such as the ि in बिल्ड, count as
    ///   clipped though nothing is cut at any size: Settings in Hindi at the largest size shows every sign whole. In a
    ///   Hindi or Bengali walk that includes clipped text the audit can't tie to an element, so can't name.
    /// - Contrast on such text. Bold Bengali's thin strokes and conjuncts read as "nearly passed" for colours at
    ///   11.9:1 (the gallery's step bar, "পরবর্তী").
    /// Clipping and contrast in the same layout and colours still show in the other languages' walks, and the theme
    /// check measures every colour pair.
    public static func isTallScriptMisread(_ finding: AuditFinding, language: String) -> Bool {
        let tallLabel = finding.label.unicodeScalars.contains { tallScripts.contains($0.value) }
        switch finding.kind {
        case .textClipped: return tallLabel || (!finding.hasElement && tallScriptLanguages.contains(language))
        case .contrast: return tallLabel
        default: return false
        }
    }
}

/// Text that didn't come through a String Catalog: in the bounded-string pseudolanguage every localized string shows
/// as `[# … #]`, so a visible label without the brackets was written into the code. User content and the system's own
/// bar buttons are set aside by identifier prefix, and the nine languages' own names (`languageNames`) wherever
/// they appear.
public enum HardcodedText {
    /// "English", "Español", "日本語": each of the nine languages named in itself, as a language list or a Language
    /// row shows it. They're never translated, so never hardcoded text. Named the way LocalizationKit's
    /// `AppLanguage` names them.
    public static let languageNames: [String] = ["en", "zh-Hans", "hi", "es", "bn", "fr", "ar", "pt-BR", "ja"].map { code in
        let locale = Locale(identifier: code)
        let raw = locale.localizedString(forIdentifier: code) ?? code
        return raw.prefix(1).uppercased(with: locale) + raw.dropFirst()
    }

    public static func offenders(in labels: [(identifier: String, label: String)], ignoringPrefixes prefixes: [String]) -> [String] {
        labels.compactMap { element in
            if prefixes.contains(where: { element.identifier.hasPrefix($0) }) { return nil }
            // An element that merges its children can hold bounded and unbounded text side by side.
            let unbounded = languageNames
                .reduce(element.label.replacingOccurrences(of: #"\[#.*?#\]"#, with: " ", options: .regularExpression)) {
                    $0.replacingOccurrences(of: $1, with: " ")
                }
                .trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",")))
            guard unbounded.contains(where: \.isLetter) else { return nil }
            return element.identifier.isEmpty ? "'\(unbounded)'" : "'\(unbounded)' (\(element.identifier))"
        }
    }
}
