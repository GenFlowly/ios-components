import DesignKit
import SwiftUI
import Testing
@testable import Gallery

@MainActor
@Suite("Theme snapshots")
struct ThemeSnapshotTests {
    /// A few role pairings and text roles, so a change to how the theme reaches views shows as a picture.
    @Test func roleSwatchesMatchTheirReferences() {
        assertComponentSnapshots(of: RoleSwatches(), named: "swatches")
    }
}
