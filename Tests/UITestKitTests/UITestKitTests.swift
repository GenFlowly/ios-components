import Testing
@testable import UITestKit

@Test func moduleIsNamed() {
    #expect(UITestKit.name == "UITestKit")
}
