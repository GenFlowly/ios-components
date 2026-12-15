import SwiftUI
import Testing
@testable import Gallery

/// Every component in every state, compared with its reference images under both test themes in light, dark, the
/// largest text size and right to left.
@MainActor
@Suite("Component snapshots")
struct ComponentSnapshotTests {
    @Test func rows() {
        assertComponentSnapshots(of: RowStates(), named: "rows")
    }

    @Test func buttons() {
        assertComponentSnapshots(of: ButtonStates(), named: "buttons")
    }

    @Test func iconButtons() {
        assertComponentSnapshots(of: IconButtonStates(), named: "iconButtons")
    }

    @Test func toast() {
        assertComponentSnapshots(of: ToastStates(), named: "toast")
    }

    @Test func deleteConfirmation() {
        assertComponentSnapshots(of: DeleteConfirmationStates(), named: "deleteConfirmation")
    }

    @Test func flow() {
        assertComponentSnapshots(of: FlowStates(), named: "flow")
    }

    @Test func progress() {
        assertComponentSnapshots(of: ProgressStates(), named: "progress")
    }

    @Test func statusPill() {
        assertComponentSnapshots(of: StatusPillStates(), named: "statusPill")
    }

    @Test func screens() {
        assertComponentSnapshots(of: ScreenStates(), named: "screens")
    }

    @Test func languagePicker() {
        assertComponentSnapshots(of: LanguagePickerStates(chosen: nil), named: "system")
        assertComponentSnapshots(of: LanguagePickerStates(chosen: "ar"), named: "arabic")
    }
}
