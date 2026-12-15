import XCTest

final class GalleryUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testGalleryLaunches() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Gallery"].waitForExistence(timeout: 10))
    }

    /// The theme page under both test themes, in light and dark, kept as attachments for review.
    @MainActor
    func testThemePageUnderBothThemes() throws {
        for theme in ["warm", "brand"] {
            for appearance in ["light", "dark"] {
                let app = XCUIApplication()
                app.launchArguments = ["-galleryTheme", theme, "-galleryAppearance", appearance]
                app.launch()
                app.buttons["gallery.page.theme"].tap()
                XCTAssertTrue(app.navigationBars["Theme"].waitForExistence(timeout: 5))
                let shot = XCTAttachment(screenshot: app.screenshot())
                shot.name = "theme-\(theme)-\(appearance)"
                shot.lifetime = .keepAlways
                add(shot)
                app.terminate()
            }
        }
    }
}
