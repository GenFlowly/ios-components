import DesignKit
import SwiftUI

/// What a screen shows when it has nothing yet: a symbol, a title, a line on how to add something, and an optional
/// button that does it.
public struct EmptyStateView: View {
    private let title: String
    private let message: String?
    private let systemImage: String?
    private let actionTitle: String?
    private let action: (() -> Void)?

    /// - Parameters:
    ///   - title: What's missing, already localized ("No notes yet").
    ///   - message: How to add one, already localized.
    ///   - systemImage: An SF Symbol above the title.
    ///   - actionTitle: The button's title, already localized; the button shows when this and `action` are given.
    ///   - action: Runs on the button.
    public init(_ title: String, message: String? = nil, systemImage: String? = nil, actionTitle: String? = nil, action: (() -> Void)? = nil) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        StateLayout(symbol: systemImage.map { ($0, .textSecondary) }, title: Text(title), message: message) {
            if let actionTitle, let action {
                ActionButton(actionTitle, kind: .primary, action: action)
            }
        }
    }
}

/// What a screen shows when its content couldn't load: a warning symbol, what went wrong, and Try again.
public struct ErrorStateView: View {
    private let title: String?
    private let message: String?
    private let retry: (() -> Void)?

    /// - Parameters:
    ///   - title: What failed, already localized; "Something went wrong" when nil.
    ///   - message: Why, or what to do, already localized.
    ///   - retry: Runs on Try again; the button shows only when given.
    public init(_ title: String? = nil, message: String? = nil, retry: (() -> Void)? = nil) {
        self.title = title
        self.message = message
        self.retry = retry
    }

    public var body: some View {
        StateLayout(symbol: ("exclamationmark.triangle", .danger), title: titleText, message: message) {
            if let retry {
                ActionButton(Text("Try again", bundle: .module, comment: "Button on a screen whose content couldn't load: loads it again. Short, under 20 characters."), kind: .secondary, action: retry)
            }
        }
    }

    private var titleText: Text {
        title.map { Text($0) } ?? Text("Something went wrong", bundle: .module, comment: "Title of a screen whose content couldn't load, when the app gives no title of its own. Under 40 characters.")
    }
}

/// What a screen shows while its content loads: a spinner and what's loading.
public struct LoadingStateView: View {
    private let label: String?
    @Environment(\.theme) private var theme

    /// - Parameter label: What's loading, already localized; "Loading…" when nil.
    public init(_ label: String? = nil) {
        self.label = label
    }

    public var body: some View {
        VStack(spacing: theme.spacing.m) {
            ProgressView()
                .tint(theme.colors.textSecondary)
                .accessibilityHidden(true)
            labelText
                .themeFont(.body)
                .foregroundStyle(theme.colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(theme.spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private var labelText: Text {
        label.map { Text($0) } ?? Text("Loading…", bundle: .module, comment: "Under a spinner on a screen whose content is loading, when the app gives no text of its own. Under 30 characters.")
    }
}

/// The centred column the empty and error screens share.
private struct StateLayout<Action: View>: View {
    let symbol: (name: String, color: Theme.Colors.Role)?
    let title: Text
    let message: String?
    @ViewBuilder let action: Action
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(spacing: theme.spacing.m) {
            if let symbol {
                Image(systemName: symbol.name)
                    .themeFont(.largeTitle)
                    .foregroundStyle(theme.colors[symbol.color])
                    .accessibilityHidden(true)
            }
            title
                .themeFont(.title)
                .foregroundStyle(theme.colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            if let message {
                Text(message)
                    .themeFont(.body)
                    .foregroundStyle(theme.colors.textSecondary)
            }
            action.padding(.top, theme.spacing.s)
        }
        .multilineTextAlignment(.center)
        .padding(theme.spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
