import XCTest

final class GalleryUITests: XCTestCase {
    @MainActor
    func testGalleryLaunches() throws {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Gallery"].waitForExistence(timeout: 10))
    }
}
