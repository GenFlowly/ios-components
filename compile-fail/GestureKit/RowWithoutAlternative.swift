// expect: missing argument for parameter 'alternatives' in call
import GestureKit
import SwiftUI

// A swipe-to-delete row with no other way to delete doesn't build.
struct Rows: View {
    @State private var openRow: Int?

    var body: some View {
        SwipeToDeleteRow(id: 1, openRow: $openRow, onDelete: {}) {
            Text("Milk")
        }
    }
}
