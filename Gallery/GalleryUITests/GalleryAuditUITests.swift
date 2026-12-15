import UITestKit
import XCTest

/// Apple's accessibility audit on every gallery page, under both test themes, in every configuration of the walk.
/// Pages are found by their `gallery.page.*` buttons, so a new page is walked without changing this test.
final class GalleryAuditUITests: AuditedUITestCase {
    private var theme = "warm"

    override var baseLaunchArguments: [String] { ["-galleryTheme", theme] }

    /// Sample data and role names on the gallery's pages are content, not copy.
    override var userContentPrefixes: [String] { ["user.", "sample."] }

    /// The gallery's own chrome (its title, page names and the theme switch) is a developer tool's, in English only.
    override func isHardcodedTextAllowed(identifier: String, label: String) -> Bool {
        identifier.hasPrefix("gallery.") || ["Gallery", "Test theme", "Warm", "Brand"].contains(label) || pageTitles.contains(label)
    }

    private var pageTitles: Set<String> = []

    func testEveryPageInEveryConfiguration() throws {
        for theme in ["warm", "brand"] {
            self.theme = theme
            for configuration in WalkMatrix.standard() {
                launch(configuration)
                XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 10))
                let pages = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'gallery.page.'"))
                let identifiers = pages.allElementsBoundByIndex.map(\.identifier)
                XCTAssertFalse(identifiers.isEmpty, "the gallery lists no pages")
                pageTitles = Set(pages.allElementsBoundByIndex.map(\.label))
                try audit("\(theme) gallery")
                for identifier in identifiers {
                    app.buttons[identifier].tap()
                    try audit("\(theme) \(identifier)")
                    screenshot("\(theme)-\(identifier)-\(configuration)")
                    app.navigationBars.buttons.element(boundBy: 0).tap()
                }
                app.terminate()
            }
        }
    }
}
