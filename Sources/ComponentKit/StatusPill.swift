import DesignKit
import SwiftUI

/// A small rounded status beside a title: "Connected", "Not set up", "Needs attention". The kind adds a symbol in a
/// status colour; the text stays in the text colour so it reads in every theme, and the text must say the status on
/// its own, as VoiceOver reads only the text.
public struct StatusPill: View {
    /// What the status means.
    public enum Kind: String, CaseIterable, Sendable {
        /// Set up and working: a check in the success colour.
        case positive
        /// A plain fact, or something not set up yet: no symbol.
        case neutral
        /// Works, but needs a look soon: a triangle in the warning colour.
        case warning
        /// Broken or refused: a cross in the danger colour.
        case negative
        /// Fixed by someone else, can't be changed here: a lock.
        case locked
    }

    private let text: String
    private let kind: Kind
    @Environment(\.theme) private var theme

    /// - Parameters:
    ///   - text: The status, already localized. Keep it to a few words.
    ///   - kind: What the status means.
    public init(_ text: String, kind: Kind = .neutral) {
        self.text = text
        self.kind = kind
    }

    public var body: some View {
        let look = StatusPillLook(kind: kind)
        HStack(spacing: theme.spacing.xs) {
            if let symbol = look.symbol {
                Image(systemName: symbol)
                    .foregroundStyle(theme.colors[look.symbolColor])
            }
            Text(text)
                .foregroundStyle(theme.colors.textPrimary)
        }
        .themeFont(.label)
        .padding(.horizontal, theme.spacing.s)
        .padding(.vertical, theme.spacing.xs)
        .background(theme.colors.surface, in: Capsule())
        .overlay(Capsule().strokeBorder(theme.colors.border))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(text))
    }
}

/// The symbol a status pill's kind shows, and its colour role.
struct StatusPillLook: Equatable {
    let symbol: String?
    let symbolColor: Theme.Colors.Role

    init(kind: StatusPill.Kind) {
        switch kind {
        case .positive: (symbol, symbolColor) = ("checkmark.circle.fill", .success)
        case .neutral: (symbol, symbolColor) = (nil, .textSecondary)
        case .warning: (symbol, symbolColor) = ("exclamationmark.triangle.fill", .warning)
        case .negative: (symbol, symbolColor) = ("xmark.octagon.fill", .danger)
        case .locked: (symbol, symbolColor) = ("lock.fill", .textSecondary)
        }
    }
}
