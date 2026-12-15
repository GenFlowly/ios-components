// expect: missing argument for parameter 'alternatives' in call
import GestureKit
import SwiftUI

// An edge swipe with no other way to go back doesn't build.
struct Page: View {
    var body: some View {
        Text("Page").edgeSwipe(.back) {}
    }
}
