// expect: 'nil' is not compatible with expected argument type 'String'
import ComponentKit
import SwiftUI

// The label can't be left out by passing nil.
@MainActor func closeButton() -> some View {
    IconButton(systemImage: "xmark", label: nil) {}
}
