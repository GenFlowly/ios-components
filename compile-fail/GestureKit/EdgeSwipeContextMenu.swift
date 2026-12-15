// expect: type 'EdgeSwipeAlternative' has no member 'contextMenuItem'
import GestureKit
import SwiftUI

// A page-wide context menu is no alternative to an edge swipe: only VoiceOver and a button are.
struct Page: View {
    var body: some View {
        Text("Page").edgeSwipe(.back, alternatives: .contextMenuItem) {}
    }
}
