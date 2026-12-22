import XCTest

/// Works each component on its gallery page the way a person would. The accessibility audit of every page is
/// `GalleryAuditUITests`, the walk.
final class GalleryPagesUITests: XCTestCase {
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
        tapTheNewButton(labelled: "Undo", besides: samples, in: app)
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

    /// Taps the button labelled `label` that isn't at any of `frames`, such as the Undo of a toast that slides in over
    /// the page's sample toasts, once it has stopped moving. It's tapped where it is, because a query's order isn't
    /// stable: an index can name a sample by the time of the tap.
    ///
    /// The frames come from one snapshot of the app per look. Reading them through a query resolves each element
    /// again, a query per frame, which on a slow runner takes long enough for the toast to leave by itself between
    /// counting the buttons and reading the last one's frame.
    @MainActor
    private func tapTheNewButton(labelled label: String, besides frames: [CGRect], in app: XCUIApplication) {
        func newFrame() -> CGRect? {
            guard let snapshot = try? app.snapshot() else { return nil }
            return Self.buttonFrames(labelled: label, in: snapshot).first { !frames.contains($0) }
        }
        var last = newFrame()
        for _ in 0..<10 {
            usleep(300_000)
            let now = newFrame()
            if now != nil, now == last { break }
            last = now
        }
        guard let frame = last else { return XCTFail("No new \(label) button") }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX, dy: frame.midY)).tap()
    }

    private static func buttonFrames(labelled label: String, in snapshot: any XCUIElementSnapshot) -> [CGRect] {
        let own = snapshot.elementType == .button && snapshot.label == label ? [snapshot.frame] : []
        return own + snapshot.children.flatMap { buttonFrames(labelled: label, in: $0) }
    }
}
