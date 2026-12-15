import DesignKit
import SwiftUI

/// A button with a visible title: the main action on a screen, a secondary one beside it, or a destructive one.
/// While `isLoading`, a spinner takes the title's place, the button keeps its size and colours and ignores taps, and
/// VoiceOver reads "In progress" after the title. Turn it off with `.disabled(_:)` as with any button.
public struct ActionButton: View {
    /// How much the button stands out.
    public enum Kind: String, CaseIterable, Sendable {
        /// The one main action: filled with the primary colour.
        case primary
        /// An action beside the main one, or one of several equal choices: outlined on the surface.
        case secondary
        /// An action that deletes or can't be taken back: filled with the danger colour.
        case destructive
    }

    private let title: Text
    private let kind: Kind
    private let isLoading: Bool
    private let fillsWidth: Bool
    private let action: () -> Void
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - title: The button's text, already localized.
    ///   - kind: How much the button stands out.
    ///   - isLoading: Shows a spinner and ignores taps while the action's work runs.
    ///   - fillsWidth: Stretches the button across the width it's offered.
    public init(_ title: String, kind: Kind = .primary, isLoading: Bool = false, fillsWidth: Bool = false, action: @escaping () -> Void) {
        self.init(Text(title), kind: kind, isLoading: isLoading, fillsWidth: fillsWidth, action: action)
    }

    /// For the library's own buttons, whose titles come from its String Catalog in the environment's language.
    init(_ title: Text, kind: Kind = .primary, isLoading: Bool = false, fillsWidth: Bool = false, action: @escaping () -> Void) {
        self.title = title
        self.kind = kind
        self.isLoading = isLoading
        self.fillsWidth = fillsWidth
        self.action = action
    }

    public var body: some View {
        let state = ButtonState(kind: kind, isEnabled: isEnabled, isLoading: isLoading)
        let shape = RoundedRectangle(cornerRadius: theme.radii.l, style: .continuous)
        Button(role: kind == .destructive ? .destructive : nil, action: action) {
            ZStack {
                if state.showsSpinner {
                    titleText.hidden()
                    ProgressView()
                        .tint(theme.colors[state.palette.foreground])
                        .accessibilityHidden(true)
                } else {
                    titleText
                }
            }
            .foregroundStyle(theme.colors[state.palette.foreground])
            .padding(.horizontal, theme.spacing.l)
            .padding(.vertical, theme.spacing.s)
            .frame(minWidth: 44, maxWidth: fillsWidth ? .infinity : nil, minHeight: 44) // values: minimum tap target
            .background(theme.colors[state.palette.fill], in: shape)
            .overlay {
                if let border = state.palette.border {
                    shape.strokeBorder(theme.colors[border])
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(PressableStyle())
        .disabled(!state.acceptsTaps)
        .accessibilityLabel(title)
        .accessibilityValue(state.showsSpinner ? Text("In progress", bundle: .module, comment: "VoiceOver value while work runs: read after a button's title while its action runs, and after what a moving progress bar is for. Short, under 20 characters.") : Text(verbatim: ""))
    }
}

private extension ActionButton {
    var titleText: some View {
        title
            .themeFont(.headline)
            .multilineTextAlignment(.center)
    }
}

/// What an `ActionButton` draws and whether it takes a tap, from its kind, whether it's enabled and whether its work
/// is running.
struct ButtonState: Equatable {
    /// The colour roles a button is drawn in.
    struct Palette: Equatable {
        let fill: Theme.Colors.Role
        let foreground: Theme.Colors.Role
        let border: Theme.Colors.Role?
    }

    let kind: ActionButton.Kind
    let isEnabled: Bool
    let isLoading: Bool

    var acceptsTaps: Bool { isEnabled && !isLoading }
    var showsSpinner: Bool { isLoading }

    /// A disabled button of any kind is the same quiet grey, so its kind never suggests it can be tapped. A loading
    /// button keeps its kind's colours: the work is under way, not refused.
    var palette: Palette {
        guard isEnabled else { return Palette(fill: .surfaceVariant, foreground: .textSecondary, border: nil) }
        return switch kind {
        case .primary: Palette(fill: .primary, foreground: .onPrimary, border: nil)
        case .secondary: Palette(fill: .surface, foreground: .textPrimary, border: .border)
        case .destructive: Palette(fill: .danger, foreground: .onDanger, border: nil)
        }
    }
}
