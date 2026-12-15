import DesignKit
import SwiftUI

/// A short message that confirms something happened, optionally with one action such as Undo. Show it with
/// `.toast(_:)`; it leaves by itself after `duration(voiceOverRunning:)`.
public struct Toast: Identifiable, Equatable {
    /// The action button's title.
    public enum ActionTitle: Equatable, Sendable {
        /// "Undo", from the library's own translations.
        case undo
        /// A title of the app's own, already localized.
        case custom(String)
    }

    public let id: UUID
    public let message: String
    public let systemImage: String?
    public let actionTitle: ActionTitle?
    let action: (@MainActor () -> Void)?

    /// A plain confirmation with nothing to undo.
    /// - Parameters:
    ///   - message: What happened, already localized. Keep it to a line or two.
    ///   - systemImage: An SF Symbol before the message.
    public init(_ message: String, systemImage: String? = nil) {
        self.init(message, systemImage: systemImage, actionTitle: nil, action: nil)
    }

    /// A confirmation with one action.
    /// - Parameters:
    ///   - message: What happened, already localized. Keep it to a line or two.
    ///   - systemImage: An SF Symbol before the message.
    ///   - actionTitle: The action's title.
    ///   - action: Runs when the action is tapped; the toast then leaves.
    public init(_ message: String, systemImage: String? = nil, actionTitle: ActionTitle, action: @escaping @MainActor () -> Void) {
        self.init(message, systemImage: systemImage, actionTitle: Optional(actionTitle), action: action)
    }

    private init(_ message: String, systemImage: String?, actionTitle: ActionTitle?, action: (@MainActor () -> Void)?) {
        id = UUID()
        self.message = message
        self.systemImage = systemImage
        self.actionTitle = actionTitle
        self.action = action
    }

    /// "Deleted" with an Undo button: the usual way to make a delete safe without asking first.
    public static func undo(_ message: String, systemImage: String? = nil, undo: @escaping @MainActor () -> Void) -> Toast {
        Toast(message, systemImage: systemImage, actionTitle: .undo, action: undo)
    }

    /// How long the toast stays. An action needs time to reach, and more with VoiceOver, which reads the message
    /// first and then moves to the button.
    public func duration(voiceOverRunning: Bool) -> Duration {
        switch (actionTitle != nil, voiceOverRunning) {
        case (false, false): .seconds(4)
        case (true, false): .seconds(7)
        case (false, true): .seconds(8)
        case (true, true): .seconds(14)
        }
    }

    public static func == (lhs: Toast, rhs: Toast) -> Bool { lhs.id == rhs.id }
}

/// How a toast looks: the message in the background colour on a text-coloured bar, an optional symbol before it and
/// an optional action after it, or under it at accessibility text sizes. `.toast(_:)` shows one; use this directly
/// only to place a toast yourself.
public struct ToastView: View {
    private let toast: Toast
    private let onAction: @MainActor () -> Void
    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameters:
    ///   - toast: What to show.
    ///   - onAction: Runs after the toast's own action, to take the toast away.
    public init(_ toast: Toast, onAction: @escaping @MainActor () -> Void = {}) {
        self.toast = toast
        self.onAction = onAction
    }

    public var body: some View {
        let stacks = RowLayout(dynamicTypeSize: dynamicTypeSize).stacks
        Group {
            // At accessibility sizes the action goes under the message, as a row's value goes under its label: side
            // by side, a wide action title ("取り消す") leaves the message a sliver.
            if stacks {
                VStack(alignment: .trailing, spacing: theme.spacing.xs) {
                    messageLine
                    actionButton
                }
            } else {
                HStack(spacing: theme.spacing.m) {
                    messageLine
                    actionButton
                }
            }
        }
        .foregroundStyle(theme.colors.background)
        .padding(.leading, theme.spacing.l)
        // A button beside the message brings its own padding; text at the edge, or a button under it, gets the bar's.
        .padding(.trailing, toast.actionTitle == nil || stacks ? theme.spacing.l : theme.spacing.xs)
        .padding(.vertical, theme.spacing.s)
        .frame(minHeight: 44) // values: minimum tap target
        .background(theme.colors.textPrimary, in: RoundedRectangle(cornerRadius: theme.radii.l, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private var messageLine: some View {
        HStack(spacing: theme.spacing.m) {
            if let systemImage = toast.systemImage {
                Image(systemName: systemImage)
                    .themeFont(.body)
                    .accessibilityHidden(true)
            }
            Text(toast.message)
                .themeFont(.callout)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder private var actionButton: some View {
        if let title = toast.actionTitle {
            Button {
                toast.action?()
                onAction()
            } label: {
                actionText(title)
                    .themeFont(.headline)
                    .padding(.horizontal, theme.spacing.s)
                    .frame(minWidth: 44, minHeight: 44) // values: minimum tap target
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func actionText(_ title: Toast.ActionTitle) -> Text {
        switch title {
        case .undo: Text("Undo", bundle: .module, comment: "Button on a short message at the bottom of the screen that reverses what just happened, such as a delete. One short word or phrase, under 12 characters in English.")
        case let .custom(text): Text(text)
        }
    }
}

public extension View {
    /// Shows `toast` at the bottom of this view, announces it to VoiceOver, and takes it away after its duration or
    /// once its action runs. Setting another toast replaces the one showing. With Reduce Motion it fades instead of
    /// sliding.
    func toast(_ toast: Binding<Toast?>) -> some View {
        modifier(ToastPresenter(toast: toast))
    }
}

private struct ToastPresenter: ViewModifier {
    @Binding var toast: Toast?
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverRunning

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let shown = toast {
                    ToastView(shown) { dismiss(shown) }
                        .padding(theme.spacing.l)
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                        .accessibilityAction(.escape) { dismiss(shown) }
                        .task(id: shown.id) {
                            AccessibilityNotification.Announcement(shown.message).post()
                            try? await Task.sleep(for: shown.duration(voiceOverRunning: voiceOverRunning))
                            dismiss(shown)
                        }
                }
            }
            .animation(.default, value: toast)
    }

    private func dismiss(_ shown: Toast) {
        if toast == shown {
            toast = nil
        }
    }
}
