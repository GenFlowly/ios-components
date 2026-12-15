// expect: missing argument for parameter 'label' in call
import ComponentKit
import SwiftUI

// An icon has no text for VoiceOver to read, so an icon button without a label doesn't build.
@MainActor func deleteButton() -> some View {
    IconButton(systemImage: "trash") {}
}
