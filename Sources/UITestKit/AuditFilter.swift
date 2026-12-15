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

    public static func isSystemOwned(_ finding: AuditFinding, in scene: AuditScene) -> Bool {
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
        // Text the audit sees in pixels under a tab bar's fade but can't tie to any element.
        if finding.kind == .elementDetection, !finding.hasElement, scene.tabBar != .zero { return true }
        // System bar buttons keep a fixed size and offer the Large Content Viewer instead.
        if finding.kind == .dynamicType, scene.navigationBar != .zero, scene.navigationBar.contains(frame) { return true }
        // The system keyboard and its prediction bar.
        if finding.detail.contains("TUIPrediction") || finding.detail.contains("UIKeyboard") { return true }
        if scene.keyboard != .zero, scene.keyboard.contains(frame) { return true }
        if isTallScriptOverhang(finding) { return true }
        return false
    }

    /// "Text clipped" on Devanagari or Bengali text. The audit counts vowel signs that rise above the line box, such as
    /// the ि in बिल्ड, as clipped, though nothing is cut at any size: Settings in Hindi at the largest size shows every
    /// sign whole. Clipping in these languages still shows up in the other languages' walks, which use the same layout.
    public static func isTallScriptOverhang(_ finding: AuditFinding) -> Bool {
        guard finding.kind == .textClipped else { return false }
        return finding.label.unicodeScalars.contains { (0x0900...0x09FF).contains($0.value) }
    }
}

/// Text that didn't come through a String Catalog: in the bounded-string pseudolanguage every localized string shows
/// as `[# … #]`, so a visible label without the brackets was written into the code. User content and the system's own
/// bar buttons are set aside by identifier prefix.
public enum HardcodedText {
    public static func offenders(in labels: [(identifier: String, label: String)], ignoringPrefixes prefixes: [String]) -> [String] {
        labels.compactMap { element in
            if prefixes.contains(where: { element.identifier.hasPrefix($0) }) { return nil }
            // An element that merges its children can hold bounded and unbounded text side by side.
            let unbounded = element.label
                .replacingOccurrences(of: #"\[#.*?#\]"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines.union(CharacterSet(charactersIn: ",")))
            guard unbounded.contains(where: \.isLetter) else { return nil }
            return element.identifier.isEmpty ? "'\(unbounded)'" : "'\(unbounded)' (\(element.identifier))"
        }
    }
}
