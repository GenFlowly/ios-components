// expect: missing argument for parameter 'label' in call
import ComponentKit
import SwiftUI

// An icon from the app's asset catalog needs a label too.
@MainActor func shareButton() -> some View {
    IconButton(image: Image("share"), kind: .filled) {}
}
