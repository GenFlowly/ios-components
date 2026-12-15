import DesignKit
import SwiftUI

/// A button that shows only an icon. An icon has no text for VoiceOver to read, so `label` is required: a button
/// without one doesn't compile. The tap target is at least 44 × 44 points and the icon grows with the text size.
public struct IconButton: View {
    /// How much the button stands out.
    public enum Kind: String, CaseIterable, Sendable {
        /// The icon alone, in the text colour: toolbars, rows, cards.
        case plain
        /// The icon on a primary-coloured circle: a screen's main action.
        case filled
        /// The icon in the danger colour: an action that deletes.
        case destructive
    }

    private let image: Image
    private let label: String
    private let kind: Kind
    private let action: () -> Void
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - systemImage: An SF Symbol name.
    ///   - label: What the button does, already localized, for VoiceOver and Voice Control ("Delete", "Share").
    ///   - kind: How much the button stands out.
    public init(systemImage: String, label: String, kind: Kind = .plain, action: @escaping () -> Void) {
        self.init(image: Image(systemName: systemImage), label: label, kind: kind, action: action)
    }

    /// - Parameters:
    ///   - image: The icon, for one from the app's asset catalog. Use a template image so it takes the kind's colour.
    ///   - label: What the button does, already localized, for VoiceOver and Voice Control ("Delete", "Share").
    ///   - kind: How much the button stands out.
    public init(image: Image, label: String, kind: Kind = .plain, action: @escaping () -> Void) {
        self.image = image
        self.label = label
        self.kind = kind
        self.action = action
    }

    public var body: some View {
        let palette = IconButtonPalette(kind: kind, isEnabled: isEnabled)
        Button(role: kind == .destructive ? .destructive : nil, action: action) {
            image
                .themeFont(.headline)
                .foregroundStyle(theme.colors[palette.foreground])
                .padding(theme.spacing.s)
                .frame(minWidth: 44, minHeight: 44) // values: minimum tap target
                .background {
                    if let fill = palette.fill {
                        Circle().fill(theme.colors[fill])
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(Text(label))
    }
}

/// The colour roles an `IconButton` is drawn in.
struct IconButtonPalette: Equatable {
    let foreground: Theme.Colors.Role
    let fill: Theme.Colors.Role?

    init(kind: IconButton.Kind, isEnabled: Bool) {
        switch (kind, isEnabled) {
        case (.filled, true): (foreground, fill) = (.onPrimary, .primary)
        case (.filled, false): (foreground, fill) = (.textSecondary, .surfaceVariant)
        case (.destructive, true): (foreground, fill) = (.danger, nil)
        case (.plain, true): (foreground, fill) = (.textPrimary, nil)
        case (_, false): (foreground, fill) = (.textSecondary, nil)
        }
    }
}
