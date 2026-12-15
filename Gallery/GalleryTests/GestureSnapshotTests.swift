import DesignKit
import SwiftUI
import Testing
@testable import Gallery

@MainActor
@Suite("Gesture snapshots")
struct GestureSnapshotTests {
    /// At rest with its buttons, part-way to the next card with both labels, and against the rubber band.
    @Test func pagerStatesMatchTheirReferences() {
        assertComponentSnapshots(of: PagerStates(), named: "pager")
    }

    /// Closed, parked on Delete, past the point where letting go deletes, and with its own Delete button.
    @Test func rowStatesMatchTheirReferences() {
        assertComponentSnapshots(of: SwipeRowStates(), named: "rows")
    }
}
