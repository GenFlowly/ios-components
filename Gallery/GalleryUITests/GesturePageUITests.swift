import XCTest

/// The gestures page: each gesture works in its own zone, none takes another's swipe, vertical scrolling still
/// works, and each gesture's action can be done without the gesture.
final class GesturePageUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func openPage(_ arguments: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = arguments
        app.launch()
        app.buttons["gallery.page.gestures"].tap()
        XCTAssertTrue(app.navigationBars["Gestures"].waitForExistence(timeout: 10))
    }

    @MainActor private var width: CGFloat { app.windows.firstMatch.frame.width }
    @MainActor private var pagerStatus: XCUIElement { app.staticTexts["gestures.pager.current"] }
    @MainActor private var deletedStatus: XCUIElement { app.staticTexts["gestures.rows.deleted"] }
    @MainActor private var isOnThePage: Bool { app.navigationBars["Gestures"].exists }

    @MainActor
    private func card(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)["gestures.card.\(id)"].firstMatch
    }

    @MainActor
    private func row(_ id: String) -> XCUIElement {
        app.descendants(matching: .any)["gestures.row.\(id)"].firstMatch
    }

    /// Drags between two points given in points from the window's top-left corner.
    @MainActor
    private func drag(from start: CGPoint, to end: CGPoint, velocity: XCUIGestureVelocity = .default, hold: TimeInterval = 0) {
        let origin = app.coordinate(withNormalizedOffset: .zero)
        origin.withOffset(CGVector(dx: start.x, dy: start.y))
            .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: end.x, dy: end.y)), withVelocity: velocity, thenHoldForDuration: hold)
    }

    /// A Delete button on screen, level with `element`. GestureKit names it in the app's language.
    @MainActor
    private func deleteButton(beside element: XCUIElement, label: String = "Delete") -> XCUIElement? {
        let frame = element.frame
        return app.buttons.matching(NSPredicate(format: "label == %@", label)).allElementsBoundByIndex.first {
            $0.exists && $0.isHittable && abs($0.frame.midY - frame.midY) < frame.height / 2
        }
    }

    @MainActor
    private func waitForDeleteButton(beside element: XCUIElement, label: String = "Delete", timeout: TimeInterval = 4) -> XCUIElement? {
        let end = Date().addingTimeInterval(timeout)
        while Date() < end {
            if let button = deleteButton(beside: element, label: label) { return button }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return nil
    }

    @MainActor
    private func waitFor(_ element: XCUIElement, label: String, timeout: TimeInterval = 5, file: StaticString = #filePath, line: UInt = #line) {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: timeout), .completed, "\(element) never read \(label); it reads \(element.label)", file: file, line: line)
    }

    @MainActor
    private func settle() {
        RunLoop.current.run(until: Date().addingTimeInterval(1.2))
    }

    @MainActor
    private func keepScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    // MARK: Each gesture in its own zone

    @MainActor
    func testAnEdgeSwipeFromTheStripGoesBackEvenOverThePager() {
        openPage()
        let y = card("first").frame.midY
        drag(from: CGPoint(x: 8, y: y), to: CGPoint(x: width * 0.8, y: y))
        XCTAssertTrue(app.navigationBars["Gallery"].waitForExistence(timeout: 5), "the edge swipe wins in its strip, over the pager")
    }

    @MainActor
    func testAnEdgeSwipeFromTheStripGoesBackEvenOverARow() {
        openPage()
        let y = row("milk").frame.midY
        drag(from: CGPoint(x: 8, y: y), to: CGPoint(x: width * 0.8, y: y))
        XCTAssertTrue(app.navigationBars["Gallery"].waitForExistence(timeout: 5), "the edge swipe wins in its strip, over a row")
    }

    @MainActor
    func testASwipeStartedOutsideTheStripIsNotAnEdgeSwipe() {
        openPage()
        let cardY = card("first").frame.midY
        drag(from: CGPoint(x: 48, y: cardY), to: CGPoint(x: width * 0.9, y: cardY))
        settle()
        XCTAssertTrue(isOnThePage, "the pager took the swipe")
        XCTAssertEqual(pagerStatus.label, "Showing First", "the first card only rubber-bands")
        let milk = row("milk")
        drag(from: CGPoint(x: 48, y: milk.frame.midY), to: CGPoint(x: width * 0.9, y: milk.frame.midY))
        settle()
        XCTAssertTrue(isOnThePage, "the row took the swipe")
        XCTAssertNil(deleteButton(beside: milk), "swiping a closed row the other way leaves it closed")
    }

    @MainActor
    func testThePagerPagesSidewaysAndRubberBandsAtTheEnds() {
        openPage()
        let y = card("first").frame.midY
        drag(from: CGPoint(x: width * 0.85, y: y), to: CGPoint(x: width * 0.1, y: y))
        waitFor(pagerStatus, label: "Showing Second")
        drag(from: CGPoint(x: width * 0.85, y: y), to: CGPoint(x: width * 0.1, y: y))
        waitFor(pagerStatus, label: "Showing Third")
        keepScreenshot("pager-third")
        drag(from: CGPoint(x: width * 0.85, y: y), to: CGPoint(x: width * 0.1, y: y))
        settle()
        XCTAssertEqual(pagerStatus.label, "Showing Third", "past the last card it only rubber-bands")
        drag(from: CGPoint(x: width * 0.15, y: y), to: CGPoint(x: width * 0.9, y: y))
        waitFor(pagerStatus, label: "Showing Second")
        XCTAssertTrue(isOnThePage, "no paging swipe went back")
        XCTAssertEqual(deletedStatus.label, "Nothing deleted")
        XCTAssertNil(deleteButton(beside: row("milk")), "no paging swipe opened a row")
    }

    @MainActor
    func testARowParksOnDeleteWithAShortSwipeAndDeletesWithALongOne() throws {
        openPage()
        let milk = row("milk")
        let y = milk.frame.midY
        drag(from: CGPoint(x: width * 0.85, y: y), to: CGPoint(x: width * 0.5, y: y), velocity: .slow, hold: 0.3)
        let delete = try XCTUnwrap(waitForDeleteButton(beside: milk), "a short swipe parks the row on Delete")
        keepScreenshot("row-revealed")
        delete.tap()
        waitFor(deletedStatus, label: "Deleted Milk")
        XCTAssertFalse(milk.exists)

        let bread = row("bread")
        let breadY = bread.frame.midY
        drag(from: CGPoint(x: width * 0.95, y: breadY), to: CGPoint(x: 4, y: breadY), velocity: .fast, hold: 0.1)
        waitFor(deletedStatus, label: "Deleted Milk, Bread")
        XCTAssertEqual(pagerStatus.label, "Showing First", "no row swipe paged")
        XCTAssertTrue(isOnThePage, "no row swipe went back")
    }

    @MainActor
    func testOpeningOneRowClosesTheOtherAndATapClosesIt() throws {
        openPage()
        let milk = row("milk")
        let bread = row("bread")
        drag(from: CGPoint(x: width * 0.85, y: milk.frame.midY), to: CGPoint(x: width * 0.5, y: milk.frame.midY), velocity: .slow, hold: 0.3)
        XCTAssertNotNil(waitForDeleteButton(beside: milk))
        drag(from: CGPoint(x: width * 0.85, y: bread.frame.midY), to: CGPoint(x: width * 0.5, y: bread.frame.midY), velocity: .slow, hold: 0.3)
        XCTAssertNotNil(waitForDeleteButton(beside: bread))
        settle()
        XCTAssertNil(deleteButton(beside: milk), "opening Bread closed Milk")
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: width * 0.3, dy: bread.frame.midY)).tap()
        settle()
        XCTAssertNil(deleteButton(beside: bread), "a tap on the open row closes it")
        XCTAssertEqual(deletedStatus.label, "Nothing deleted")
    }

    @MainActor
    func testVerticalScrollingStillWorksOverEveryZone() {
        openPage()
        let first = card("first")
        let cardTop = first.frame.minY
        drag(from: CGPoint(x: width * 0.5, y: first.frame.midY), to: CGPoint(x: width * 0.5, y: first.frame.midY - 150), hold: 0.3)
        settle()
        XCTAssertLessThan(first.frame.minY, cardTop - 100, "a vertical drag over the pager scrolls the page")
        XCTAssertEqual(pagerStatus.label, "Showing First")

        let milk = row("milk")
        let rowTop = milk.frame.minY
        drag(from: CGPoint(x: width * 0.6, y: milk.frame.midY), to: CGPoint(x: width * 0.6, y: milk.frame.midY - 120), hold: 0.3)
        settle()
        XCTAssertLessThan(milk.frame.minY, rowTop - 80, "a vertical drag over a row scrolls the page")
        XCTAssertNil(deleteButton(beside: milk))

        let stripTop = milk.frame.minY
        let height = app.windows.firstMatch.frame.height
        drag(from: CGPoint(x: 8, y: height * 0.75), to: CGPoint(x: 8, y: height * 0.75 - 120), hold: 0.3)
        settle()
        XCTAssertLessThan(milk.frame.minY, stripTop - 80, "a vertical drag in the edge strip scrolls the page")
        XCTAssertTrue(isOnThePage)

        for _ in 0..<6 where !app.staticTexts["gestures.end"].isHittable { app.swipeUp() }
        XCTAssertTrue(app.staticTexts["gestures.end"].isHittable, "the page scrolls to its end")
        XCTAssertEqual(pagerStatus.label, "Showing First")
        XCTAssertEqual(deletedStatus.label, "Nothing deleted")
    }

    // MARK: Without the gestures

    @MainActor
    func testThePagerPagesWithItsButtonsAndContextMenu() {
        openPage()
        app.buttons["Next"].firstMatch.tap()
        waitFor(pagerStatus, label: "Showing Second")
        app.buttons["Previous"].firstMatch.tap()
        waitFor(pagerStatus, label: "Showing First")
        XCTAssertFalse(app.buttons["Previous"].firstMatch.isEnabled, "nothing comes before the first card")

        card("first").press(forDuration: 1.2)
        let next = app.collectionViews.buttons["Next"]
        XCTAssertTrue(next.waitForExistence(timeout: 4), "touch and hold offers Next")
        XCTAssertFalse(app.collectionViews.buttons["Previous"].exists)
        keepScreenshot("pager-context-menu")
        next.tap()
        waitFor(pagerStatus, label: "Showing Second")
    }

    @MainActor
    func testRowsDeleteFromTheirContextMenuAndButton() throws {
        openPage()
        row("eggs").press(forDuration: 1.2)
        let delete = app.collectionViews.buttons["Delete"]
        XCTAssertTrue(delete.waitForExistence(timeout: 4), "touch and hold offers Delete")
        keepScreenshot("row-context-menu")
        delete.tap()
        waitFor(deletedStatus, label: "Deleted Eggs")

        let tea = row("tea")
        let button = try XCTUnwrap(deleteButton(beside: tea), "Tea has its own Delete button")
        button.tap()
        waitFor(deletedStatus, label: "Deleted Eggs, Tea")
    }

    @MainActor
    func testTheBackButtonGoesBack() {
        openPage()
        let back = app.navigationBars["Gestures"].buttons["Back"]
        XCTAssertTrue(back.waitForExistence(timeout: 4), "the edge swipe's button")
        back.tap()
        XCTAssertTrue(app.navigationBars["Gallery"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testThePagePassesTheAccessibilityAudit() throws {
        openPage()
        try audit()
        let milk = row("milk")
        drag(from: CGPoint(x: width * 0.85, y: milk.frame.midY), to: CGPoint(x: width * 0.5, y: milk.frame.midY), velocity: .slow, hold: 0.3)
        XCTAssertNotNil(waitForDeleteButton(beside: milk))
        try audit()
    }

    /// Apple's accessibility audit, naming the element behind each issue.
    @MainActor
    private func audit() throws {
        try app.performAccessibilityAudit { issue in
            print("Audit issue: \(issue.compactDescription) on \(issue.element?.debugDescription ?? "no element")")
            return false
        }
    }

    // MARK: Right to left

    @MainActor
    func testRightToLeftTheGesturesMirror() throws {
        openPage(["-AppleLanguages", "(ar)", "-AppleLocale", "ar"])
        let y = card("first").frame.midY
        drag(from: CGPoint(x: width * 0.15, y: y), to: CGPoint(x: width * 0.9, y: y))
        waitFor(pagerStatus, label: "Showing Second")

        let milk = row("milk")
        drag(from: CGPoint(x: width * 0.15, y: milk.frame.midY), to: CGPoint(x: width * 0.5, y: milk.frame.midY), velocity: .slow, hold: 0.3)
        let delete = try XCTUnwrap(waitForDeleteButton(beside: milk, label: "حذف"), "a short swipe toward the right parks the row on Delete, in Arabic")
        XCTAssertLessThan(delete.frame.midX, width / 2, "Delete is on the row's trailing side, the left")
        keepScreenshot("rtl-row-revealed")
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: width * 0.8, dy: milk.frame.midY)).tap()
        settle()

        drag(from: CGPoint(x: 8, y: y), to: CGPoint(x: width * 0.8, y: y))
        settle()
        XCTAssertTrue(isOnThePage, "the left edge is not the leading edge right to left")
        drag(from: CGPoint(x: width - 8, y: y), to: CGPoint(x: width * 0.2, y: y))
        XCTAssertTrue(app.navigationBars["Gallery"].waitForExistence(timeout: 5), "the edge swipe starts on the right")
    }
}
