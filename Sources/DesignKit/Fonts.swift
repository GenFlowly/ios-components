import SwiftUI
import UIKit

public extension Theme {
    /// The text roles components use. Every role follows Dynamic Type: the app picks the face and weight, and the
    /// size grows and shrinks with the person's text size setting.
    struct Fonts: Sendable {
        public let largeTitle: TextStyle
        public let title: TextStyle
        public let headline: TextStyle
        public let body: TextStyle
        public let callout: TextStyle
        public let caption: TextStyle
        /// Small labels and chips.
        public let label: TextStyle

        public init(
            largeTitle: TextStyle, title: TextStyle, headline: TextStyle, body: TextStyle,
            callout: TextStyle, caption: TextStyle, label: TextStyle
        ) {
            self.largeTitle = largeTitle
            self.title = title
            self.headline = headline
            self.body = body
            self.callout = callout
            self.caption = caption
            self.label = label
        }

        public enum Role: String, CaseIterable, Sendable {
            case largeTitle, title, headline, body, callout, caption, label
        }

        public subscript(role: Role) -> TextStyle {
            switch role {
            case .largeTitle: largeTitle
            case .title: title
            case .headline: headline
            case .body: body
            case .callout: callout
            case .caption: caption
            case .label: label
            }
        }
    }
}

/// One text role's face. `system` uses the system font at a Dynamic Type style; `custom` uses a bundled font whose
/// size scales relative to a Dynamic Type style, so it still follows the person's text size.
public struct TextStyle: Sendable, Equatable {
    enum Face: Sendable, Equatable {
        case system(design: Font.Design?, weight: Font.Weight?)
        case custom(name: String, size: CGFloat, weight: Font.Weight?)
    }

    let face: Face
    public let relativeTo: Font.TextStyle

    public static func system(_ style: Font.TextStyle, design: Font.Design? = nil, weight: Font.Weight? = nil) -> TextStyle {
        TextStyle(face: .system(design: design, weight: weight), relativeTo: style)
    }

    public static func custom(_ name: String, size: CGFloat, relativeTo style: Font.TextStyle, weight: Font.Weight? = nil) -> TextStyle {
        TextStyle(face: .custom(name: name, size: size, weight: weight), relativeTo: style)
    }

    public var font: Font {
        switch face {
        case let .system(design, weight):
            Font.system(relativeTo, design: design, weight: weight)
        case let .custom(name, size, weight):
            weight.map { Font.custom(name, size: size, relativeTo: relativeTo).weight($0) } ?? Font.custom(name, size: size, relativeTo: relativeTo)
        }
    }

    /// The UIKit style the size scales with, for measuring a line's height at the current text size.
    public var uiTextStyle: UIFont.TextStyle {
        switch relativeTo {
        case .largeTitle: .largeTitle
        case .title: .title1
        case .title2: .title2
        case .title3: .title3
        case .headline: .headline
        case .subheadline: .subheadline
        case .callout: .callout
        case .footnote: .footnote
        case .caption: .caption1
        case .caption2: .caption2
        default: .body
        }
    }
}

public extension View {
    /// Draws text in one of the theme's text roles.
    func themeFont(_ role: Theme.Fonts.Role) -> some View {
        modifier(ThemeFont(role: role))
    }
}

private struct ThemeFont: ViewModifier {
    @Environment(\.theme) private var theme
    let role: Theme.Fonts.Role

    func body(content: Content) -> some View {
        content.font(theme.fonts[role].font)
    }
}
