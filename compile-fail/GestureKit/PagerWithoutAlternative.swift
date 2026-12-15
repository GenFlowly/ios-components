// expect: missing argument for parameter 'alternatives' in call
import GestureKit
import SwiftUI

// A pager with no other way to page doesn't build.
struct Page: Identifiable {
    let id: Int
}

struct Pages: View {
    @State private var selection = 0

    var body: some View {
        Pager([Page(id: 0), Page(id: 1)], selection: $selection) { _ in Text("Page") } content: { page in
            Text("\(page.id)")
        }
    }
}
