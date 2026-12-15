// expect: missing argument for parameter 'onDanger'
import DesignKit
import SwiftUI

// An app that leaves out a colour role doesn't build.
let colors = Theme.Colors(
    primary: .clear, onPrimary: .clear, secondary: .clear, onSecondary: .clear,
    background: .clear, surface: .clear, surfaceVariant: .clear,
    textPrimary: .clear, textSecondary: .clear, border: .clear, focus: .clear,
    success: .clear, warning: .clear, danger: .clear
)
