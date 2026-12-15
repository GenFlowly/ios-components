import SwiftUI

/// Dims a button while it's pressed and leaves it as it is otherwise. Unlike `.plain`, it doesn't fade a disabled
/// button too: `ActionButton` and `IconButton` draw their own disabled colours, and a loading button keeps its
/// kind's colours while it refuses taps.
struct PressableStyle: ButtonStyle {
    static let pressedOpacity = 0.6 // values: the press feedback system buttons give, not a colour

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? Self.pressedOpacity : 1)
    }
}
