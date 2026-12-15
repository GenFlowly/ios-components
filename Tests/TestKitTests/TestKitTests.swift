import Testing
@testable import TestKit

@Test func moduleIsNamed() {
    #expect(TestKit.name == "TestKit")
}
