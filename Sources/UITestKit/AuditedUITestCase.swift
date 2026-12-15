import XCTest

/// A UI test case that launches the app in a walk configuration and runs Apple's accessibility audit on each screen.
/// Subclass it, set `baseLaunchArguments` for the app's own seeding, and call `launch(_:)` then `audit(_:)` per screen:
///
///     for configuration in WalkMatrix.standard() {
///         launch(configuration)
///         try audit("Today")
///     }
///
/// Override `isAllowed(_:)` for findings that belong to the app's own screens and are known not to be defects.
@MainActor
open class AuditedUITestCase: XCTestCase {
    public var app: XCUIApplication!
    public private(set) var configuration = WalkConfiguration()

    /// The app's own launch arguments (seeded data, a fixed clock, a reset), added to every launch.
    open var baseLaunchArguments: [String] { [] }

    /// Identifier prefixes whose text is user content or sample data, so the bounded-string walk leaves it alone.
    open var userContentPrefixes: [String] { ["user."] }

    /// An app-specific allowance: return true to set a finding aside. Say why next to each rule.
    open func isAllowed(_ finding: AuditFinding) -> Bool { false }

    /// Text the bounded-string walk may find without brackets, such as a developer tool's own chrome.
    open func isHardcodedTextAllowed(identifier: String, label: String) -> Bool { false }

    open override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    open override func tearDown() {
        XCUIDevice.shared.appearance = .light
        super.tearDown()
    }

    /// Launches the app afresh in `configuration`. The appearance is set on the device.
    public func launch(_ configuration: WalkConfiguration, extra: [String] = []) {
        self.configuration = configuration
        XCUIDevice.shared.appearance = configuration.appearance == .dark ? .dark : .light
        app = XCUIApplication()
        app.launchArguments = baseLaunchArguments + configuration.launchArguments + extra
        app.launch()
    }

    /// Apple's audit on the current screen. A finding has to show up on two passes two seconds apart to count:
    /// right after a scroll or a focus change, the accessibility tree can still hold the old frames, and the audit
    /// then reads contrast for text over pixels that belong to something else. Real defects show on every pass.
    /// The bounded-string configuration only checks for visible text that skipped the String Catalog: its `[# … #]`
    /// brackets lengthen every string, so layout findings there come from the brackets. The nine languages cover
    /// layout.
    public func audit(_ screen: String, file: StaticString = #filePath, line: UInt = #line) throws {
        waitForStillness()
        var problems: [String]
        if configuration.boundedStrings {
            problems = hardcodedText().map { "Hardcoded text: \($0)" }
        } else {
            problems = try findings()
            if !problems.isEmpty {
                sleep(2)
                problems = try findings()
            }
        }
        guard !problems.isEmpty else { return }
        screenshot("audit-failed-\(screen)-\(configuration)")
        XCTFail("\(screen) (\(configuration)):\n" + problems.joined(separator: "\n"), file: file, line: line)
    }

    /// Keeps a screenshot with the test results.
    public func screenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Waits until on-screen text stops moving, so the audit doesn't pair old frames with new pixels.
    public func waitForStillness(timeout: TimeInterval = 4) {
        usleep(600_000)
        let probe = app.staticTexts.firstMatch
        guard probe.exists else { return }
        var last = probe.frame
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            usleep(400_000)
            let now = probe.frame
            if now == last { return }
            last = now
        }
    }

    /// Visible text that didn't come through a String Catalog, in the bounded-string configuration.
    public func hardcodedText() -> [String] {
        let elements = app.staticTexts.allElementsBoundByIndex + app.buttons.allElementsBoundByIndex
        let labels = elements
            .filter { $0.exists && !$0.frame.isEmpty && !isInSystemBar($0) }
            .map { ($0.identifier, $0.label) }
            .filter { !isHardcodedTextAllowed(identifier: $0.0, label: $0.1) }
        return HardcodedText.offenders(in: labels, ignoringPrefixes: userContentPrefixes)
    }

    private func isInSystemBar(_ element: XCUIElement) -> Bool {
        let bars = app.navigationBars.allElementsBoundByIndex.map(\.frame) + app.tabBars.allElementsBoundByIndex.map(\.frame)
        return bars.contains { $0.contains(element.frame) } && element.elementType == .button && element.identifier.isEmpty
    }

    private func findings() throws -> [String] {
        let scene = AuditScene(
            window: app.windows.firstMatch.frame,
            tabBar: app.tabBars.firstMatch.exists ? app.tabBars.firstMatch.frame : .zero,
            navigationBar: app.navigationBars.firstMatch.exists ? app.navigationBars.firstMatch.frame : .zero,
            keyboard: app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame : .zero
        )
        // On a busy machine the audit can run out of time; it is tried again, with a fresh list each time.
        for attempt in 1...Self.auditAttempts {
            let found = FindingLog()
            do {
                try app.performAccessibilityAudit { issue in
                    let finding = AuditFinding(
                        kind: Self.kind(of: issue.auditType),
                        frame: issue.element?.frame ?? .zero,
                        hasElement: issue.element != nil,
                        label: issue.element?.label ?? "",
                        identifier: issue.element?.identifier ?? "",
                        summary: issue.compactDescription,
                        detail: issue.detailedDescription
                    )
                    if !AuditFilter.isSystemOwned(finding, in: scene, language: self.configuration.language), !self.isAllowed(finding) {
                        found.append(finding.description)
                    }
                    return true
                }
                return found.items
            } catch let error as NSError where Self.isTimeout(error) && attempt < Self.auditAttempts {
                sleep(3)
            }
        }
        return []
    }

    /// How many times an audit that runs out of time is tried, for a walk of its own.
    public nonisolated static let auditAttempts = 3

    /// Whether the audit gave up for lack of time, as it can on a busy machine, so is worth trying again.
    public nonisolated static func isTimeout(_ error: NSError) -> Bool {
        (error.domain == "com.apple.xcode.xctest.accessibilityAudit" && error.code == -56)
            || (error.domain == "com.apple.dt.XCTest.XCTFuture" && error.code == 1000)
    }

    /// The finding kind for an audit issue's type, for a walk of its own that filters with `AuditFilter`.
    public nonisolated static func kind(of type: XCUIAccessibilityAuditType) -> AuditFinding.Kind {
        switch type {
        case .contrast: .contrast
        case .elementDetection: .elementDetection
        case .hitRegion: .hitRegion
        case .sufficientElementDescription: .sufficientElementDescription
        case .dynamicType: .dynamicType
        case .textClipped: .textClipped
        case .trait: .trait
        default: .other
        }
    }
}

/// Collects findings from the audit's callback.
final class FindingLog: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String] = []
    func append(_ item: String) { lock.withLock { storage.append(item) } }
    var items: [String] { lock.withLock { storage } }
}
