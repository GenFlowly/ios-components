import SwiftUI

public extension Theme {
    /// The colour roles components use. Every role is a required argument, so an app that leaves one out doesn't
    /// compile. Each colour should come from the app's asset catalog with an Any (light) and a Dark appearance.
    struct Colors: Sendable {
        public let primary: Color
        public let onPrimary: Color
        public let secondary: Color
        public let onSecondary: Color
        public let background: Color
        public let surface: Color
        public let surfaceVariant: Color
        public let textPrimary: Color
        public let textSecondary: Color
        public let border: Color
        public let focus: Color
        public let success: Color
        public let warning: Color
        public let danger: Color
        public let onDanger: Color

        public init(
            primary: Color, onPrimary: Color, secondary: Color, onSecondary: Color,
            background: Color, surface: Color, surfaceVariant: Color,
            textPrimary: Color, textSecondary: Color, border: Color, focus: Color,
            success: Color, warning: Color, danger: Color, onDanger: Color
        ) {
            self.primary = primary
            self.onPrimary = onPrimary
            self.secondary = secondary
            self.onSecondary = onSecondary
            self.background = background
            self.surface = surface
            self.surfaceVariant = surfaceVariant
            self.textPrimary = textPrimary
            self.textSecondary = textSecondary
            self.border = border
            self.focus = focus
            self.success = success
            self.warning = warning
            self.danger = danger
            self.onDanger = onDanger
        }

        public enum Role: String, CaseIterable, Sendable {
            case primary, onPrimary, secondary, onSecondary
            case background, surface, surfaceVariant
            case textPrimary, textSecondary, border, focus
            case success, warning, danger, onDanger
        }

        public subscript(role: Role) -> Color {
            switch role {
            case .primary: primary
            case .onPrimary: onPrimary
            case .secondary: secondary
            case .onSecondary: onSecondary
            case .background: background
            case .surface: surface
            case .surfaceVariant: surfaceVariant
            case .textPrimary: textPrimary
            case .textSecondary: textSecondary
            case .border: border
            case .focus: focus
            case .success: success
            case .warning: warning
            case .danger: danger
            case .onDanger: onDanger
            }
        }
    }
}

/// One colour drawn on another, and the WCAG AA contrast it needs: 4.5:1 for text, 3:1 for icons, rings and other
/// graphics.
public struct ContrastPair: Sendable, Hashable, CustomStringConvertible {
    public enum Need: Double, Sendable {
        case text = 4.5
        case graphic = 3.0
    }

    public let foreground: Theme.Colors.Role
    public let background: Theme.Colors.Role
    public let need: Need

    public init(_ foreground: Theme.Colors.Role, on background: Theme.Colors.Role, need: Need) {
        self.foreground = foreground
        self.background = background
        self.need = need
    }

    public var description: String { "\(foreground.rawValue) on \(background.rawValue)" }
}

public extension Theme.Colors {
    /// Every pairing the library's components draw. TestKit's theme check holds each app's theme to these.
    static let componentPairs: [ContrastPair] = {
        var pairs: [ContrastPair] = []
        for text in [Role.textPrimary, .textSecondary] {
            for background in [Role.background, .surface, .surfaceVariant] {
                pairs.append(ContrastPair(text, on: background, need: .text))
            }
        }
        pairs.append(ContrastPair(.onPrimary, on: .primary, need: .text))
        pairs.append(ContrastPair(.onSecondary, on: .secondary, need: .text))
        pairs.append(ContrastPair(.onDanger, on: .danger, need: .text))
        pairs.append(ContrastPair(.danger, on: .background, need: .text))
        pairs.append(ContrastPair(.danger, on: .surface, need: .text))
        for graphic in [Role.primary, .focus, .success, .warning] {
            for background in [Role.background, .surface] {
                pairs.append(ContrastPair(graphic, on: background, need: .graphic))
            }
        }
        return pairs
    }()
}
