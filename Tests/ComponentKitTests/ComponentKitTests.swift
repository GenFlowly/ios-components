import Testing
@testable import ComponentKit

@Test func moduleIsNamed() {
    #expect(ComponentKit.name == "ComponentKit")
}
