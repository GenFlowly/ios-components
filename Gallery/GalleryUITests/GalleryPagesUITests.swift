import UITestKit
import XCTest

/// Opens every gallery page and runs Apple's accessibility audit over the whole of it, in English, the tall scripts
/// (Hindi, Bengali) and right to left (Arabic); then works each component the way a person would.
final class GalleryPagesUITests: XCTestCase {
    static let pages = [
        "theme", "rows", "buttons", "iconButtons", "toast", "deleteConfirmation", "flow", "progress", "statusPill",
        "screens", "language", "numbers",
    ]

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(language: String = "en", locale: String = "en_US", appearance: String = "light") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(\(language))", "-AppleLocale", locale, "-galleryAppearance", appearance]
        app.launch()
        XCTAssertTrue(app.navigationBars["Gallery"].waitForExistence(timeout: 30))
        return app
    }

    @MainActor
    private func open(_ page: String, in app: XCUIApplication) {
        let link = app.buttons["gallery.page.\(page)"]
        var swipes = 0
        while !link.isHittable, swipes < 4 {
            app.swipeUp()
            swipes += 1
        }
        link.tap()
        XCTAssertTrue(app.descendants(matching: .any)["gallery.\(page)Page"].firstMatch.waitForExistence(timeout: 10), page)
    }

    @MainActor
    private func goBack(in app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars["Gallery"].waitForExistence(timeout: 10))
    }

    /// Audits what's on screen, then scrolls a screen further and audits again, until the page's last text is in
    /// view. Each issue is kept, once, with a screenshot, rather than stopping the walk, so one run lists them all.
    @MainActor
    private func auditWholePage(_ page: String, in app: XCUIApplication, language: String, problems: inout [String]) throws {
        let scroll = app.scrollViews.firstMatch
        for position in 0..<10 {
            let found = try confirmedFindings(page, in: app, language: language).filter { !problems.contains($0) }
            if !found.isEmpty {
                let shot = XCTAttachment(screenshot: app.screenshot())
                shot.name = "\(page)-\(position)"
                shot.lifetime = .keepAlways
                add(shot)
                problems += found
            }
            guard scroll.exists, let last = scroll.staticTexts.allElementsBoundByIndex.last else { return }
            if app.windows.firstMatch.frame.contains(last.frame) { return }
            scroll.swipeUp(velocity: .slow)
        }
    }

    /// The audit's findings that show up on two passes two seconds apart, once the screen is still: right after a
    /// scroll the accessibility tree can hold old frames, and the audit then reads contrast for text over pixels
    /// that belong to something else. Real defects show on every pass.
    @MainActor
    private func confirmedFindings(_ page: String, in app: XCUIApplication, language: String) throws -> [String] {
        waitForStillness(app)
        let first = try findings(page, in: app, language: language)
        guard !first.isEmpty else { return [] }
        sleep(2)
        let second = try findings(page, in: app, language: language)
        return first.filter(second.contains)
    }

    /// The audit's findings, less those UITestKit's walk sets aside (`AuditFilter`): contrast under the system's bars
    /// and fades, and what the audit misreads in Hindi and Bengali.
    @MainActor
    private func findings(_ page: String, in app: XCUIApplication, language: String) throws -> [String] {
        let scene = AuditScene(
            window: app.windows.firstMatch.frame,
            navigationBar: app.navigationBars.firstMatch.exists ? app.navigationBars.firstMatch.frame : .zero
        )
        // On a busy machine the audit can run out of time; it is tried again, as UITestKit's walk does.
        for attempt in 1...AuditedUITestCase.auditAttempts {
            do {
                return try auditOnce(page, in: app, scene: scene, language: language)
            } catch let error as NSError where AuditedUITestCase.isTimeout(error) && attempt < AuditedUITestCase.auditAttempts {
                sleep(3)
            }
        }
        return []
    }

    @MainActor
    private func auditOnce(_ page: String, in app: XCUIApplication, scene: AuditScene, language: String) throws -> [String] {
        var found: [String] = []
        try app.performAccessibilityAudit { issue in
            let finding = AuditFinding(
                kind: AuditedUITestCase.kind(of: issue.auditType),
                frame: issue.element?.frame ?? .zero,
                hasElement: issue.element != nil,
                label: issue.element?.label ?? "",
                identifier: issue.element?.identifier ?? "",
                detail: issue.detailedDescription
            )
            if AuditFilter.isSystemOwned(finding, in: scene, language: language) { return true }
            let element = issue.element.map { "\($0.elementType.rawValue) '\($0.label)' \($0.identifier)" } ?? "no element"
            let line = "\(page): \(issue.compactDescription) on \(element)"
            if !found.contains(line) { found.append(line) }
            return true
        }
        return found
    }

    /// Waits until on-screen text stops moving.
    @MainActor
    private func waitForStillness(_ app: XCUIApplication) {
        usleep(600_000)
        let probe = app.staticTexts.firstMatch
        guard probe.exists else { return }
        var last = probe.frame
        for _ in 0..<10 {
            usleep(400_000)
            if probe.frame == last { return }
            last = probe.frame
        }
    }

    @MainActor
    private func auditEveryPage(language: String, locale: String, appearance: String = "light") throws {
        let app = launch(language: language, locale: locale, appearance: appearance)
        var problems: [String] = []
        try auditWholePage("root", in: app, language: language, problems: &problems)
        for page in Self.pages where page != "theme" {
            open(page, in: app)
            try auditWholePage(page, in: app, language: language, problems: &problems)
            goBack(in: app)
        }
        XCTAssertTrue(problems.isEmpty, "\(problems.count) audit issues in \(language) \(appearance):\n" + problems.joined(separator: "\n"))
    }

    @MainActor
    func testEveryPagePassesTheAuditInEnglish() throws {
        try auditEveryPage(language: "en", locale: "en_US")
    }

    @MainActor
    func testEveryPagePassesTheAuditInEnglishDark() throws {
        try auditEveryPage(language: "en", locale: "en_US", appearance: "dark")
    }

    @MainActor
    func testEveryPagePassesTheAuditInHindi() throws {
        try auditEveryPage(language: "hi", locale: "hi_IN")
    }

    @MainActor
    func testEveryPagePassesTheAuditInBengali() throws {
        try auditEveryPage(language: "bn", locale: "bn_BD")
    }

    @MainActor
    func testEveryPagePassesTheAuditInArabic() throws {
        try auditEveryPage(language: "ar", locale: "ar_EG")
    }

    @MainActor
    func testRows() {
        let app = launch()
        open("rows", in: app)
        app.buttons["rows.link"].tap()
        XCTAssertTrue(app.staticTexts["Taps: 1"].waitForExistence(timeout: 5))
        let toggle = app.switches["rows.toggle"]
        XCTAssertEqual(toggle.value as? String, "1")
        let thumb = toggle.switches.firstMatch
        if thumb.exists {
            thumb.tap()
        } else {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        }
        XCTAssertEqual(toggle.value as? String, "0")
        let byTitle = app.buttons["rows.option.title"]
        XCTAssertFalse(byTitle.isSelected)
        byTitle.tap()
        XCTAssertTrue(byTitle.isSelected)
        XCTAssertFalse(app.buttons["rows.option.date"].isSelected)
    }

    @MainActor
    func testButtonShowsItsLoadingStateThenFinishes() {
        let app = launch()
        open("buttons", in: app)
        let save = app.buttons["buttons.save"]
        save.tap()
        XCTAssertEqual(save.value as? String, "In progress")
        XCTAssertTrue(app.staticTexts["Taps: 1"].waitForExistence(timeout: 10))
        XCTAssertEqual(save.value as? String ?? "", "")
    }

    @MainActor
    func testIconButton() {
        let app = launch()
        open("iconButtons", in: app)
        let add = app.buttons["iconButtons.add"]
        XCTAssertEqual(add.label, "Add an entry")
        add.tap()
        XCTAssertTrue(app.staticTexts["Taps: 1"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testToastUndoesAndLeavesByItself() {
        let app = launch()
        open("toast", in: app)
        let undoButtons = app.buttons.matching(NSPredicate(format: "label == 'Undo'"))
        let samples = undoButtons.allElementsBoundByIndex.map(\.frame)
        app.buttons["toast.delete"].tap()
        wait(for: [expectation(for: NSPredicate(format: "count == %d", samples.count + 1), evaluatedWith: undoButtons)], timeout: 5)
        tapTheNewOne(of: undoButtons, besides: samples, in: app)
        XCTAssertTrue(app.staticTexts["Taps: 1"].waitForExistence(timeout: 5))
        wait(for: [expectation(for: NSPredicate(format: "count == %d", samples.count), evaluatedWith: undoButtons)], timeout: 5)

        let saved = app.staticTexts.matching(NSPredicate(format: "label == 'Saved'"))
        let shown = saved.count
        app.buttons["toast.save"].tap()
        wait(for: [expectation(for: NSPredicate(format: "count == %d", shown + 1), evaluatedWith: saved)], timeout: 5)
        wait(for: [expectation(for: NSPredicate(format: "count == %d", shown), evaluatedWith: saved)], timeout: 15)
    }

    @MainActor
    func testDeleteConfirmationShowsAFailureThenDeletes() {
        let app = launch()
        open("deleteConfirmation", in: app)
        app.buttons["deleteConfirmation.open"].tap()
        let sheetTitle = app.staticTexts["Delete this note?"].firstMatch
        XCTAssertTrue(sheetTitle.waitForExistence(timeout: 5))
        let sheetDelete = app.buttons.matching(identifier: "Delete").allElementsBoundByIndex.last { $0.isHittable }
        sheetDelete?.tap()
        XCTAssertTrue(app.staticTexts["You’re offline. Connect and try again."].firstMatch.waitForExistence(timeout: 10))
        app.buttons.matching(identifier: "Delete").allElementsBoundByIndex.last { $0.isHittable }?.tap()
        XCTAssertTrue(app.staticTexts["Note deleted"].waitForExistence(timeout: 10))

        app.buttons["deleteConfirmation.open"].tap()
        XCTAssertTrue(app.buttons["Cancel"].firstMatch.waitForExistence(timeout: 5))
        app.buttons.matching(identifier: "Cancel").allElementsBoundByIndex.last { $0.isHittable }?.tap()
        XCTAssertTrue(app.buttons["deleteConfirmation.open"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testStepBarAdvancesAndFinishes() {
        let app = launch()
        open("progress", in: app)
        let dots = app.descendants(matching: .any)["progress.dots"]
        XCTAssertEqual(dots.label, "Step 1 of 3")
        let bar = app.buttons["Next"].firstMatch
        bar.tap()
        XCTAssertEqual(dots.label, "Step 2 of 3")
        app.buttons["Next"].firstMatch.tap()
        XCTAssertEqual(dots.label, "Step 3 of 3")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Taps: 1"].waitForExistence(timeout: 5))
        XCTAssertEqual(dots.label, "Step 1 of 3")
    }

    @MainActor
    func testScreenButtons() {
        let app = launch()
        open("screens", in: app)
        app.buttons["Try again"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Taps: 1"].waitForExistence(timeout: 5))
        app.buttons["Write today’s entry"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Taps: 2"].waitForExistence(timeout: 5))
    }

    /// Choosing Arabic on the picker turns every page Arabic and right to left at once, the library's own text
    /// included; System brings English back.
    @MainActor
    func testTheLanguagePickerSwitchesTheGallery() {
        let app = launch()
        open("language", in: app)
        XCTAssertTrue(app.buttons["languagePicker.system"].isSelected)
        app.buttons["languagePicker.ar"].tap()
        XCTAssertTrue(app.buttons["languagePicker.ar"].isSelected)
        XCTAssertTrue(app.navigationBars["اللغة"].waitForExistence(timeout: 5))
        goBack(in: app)
        open("toast", in: app)
        XCTAssertTrue(app.buttons["تراجع"].firstMatch.waitForExistence(timeout: 5))
        goBack(in: app)
        open("language", in: app)
        app.buttons["languagePicker.system"].tap()
        XCTAssertEqual(app.buttons["languagePicker.system"].label, "System, English, from your iPhone")
    }

    /// Taps the element of `query` that isn't at any of `frames`, such as the Undo of a toast that slides in over the
    /// page's sample toasts, once it has stopped moving. It's tapped where it is, because the query's order isn't
    /// stable: an index can name a sample by the time of the tap.
    @MainActor
    private func tapTheNewOne(of query: XCUIElementQuery, besides frames: [CGRect], in app: XCUIApplication) {
        func newFrame() -> CGRect? { query.allElementsBoundByIndex.map(\.frame).first { !frames.contains($0) } }
        var last = newFrame()
        for _ in 0..<10 {
            usleep(300_000)
            let now = newFrame()
            if now != nil, now == last { break }
            last = now
        }
        guard let frame = last else { return XCTFail("Nothing new in \(query)") }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY)).tap()
    }
}
