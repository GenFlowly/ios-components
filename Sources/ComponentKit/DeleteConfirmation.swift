import DesignKit
import SwiftUI

/// Where a delete that was asked about stands.
public enum DeletePhase: Equatable, Sendable {
    /// Waiting for the person to choose Delete or Cancel.
    case asking
    /// The delete is running: both buttons are off and the confirmation can't be dismissed.
    case deleting
    /// The last attempt failed; the reason, already localized, shows above the buttons and Delete tries again.
    case failed(String)

    var isDeleting: Bool { self == .deleting }
    var canCancel: Bool { !isDeleting }

    var error: String? {
        if case let .failed(reason) = self { reason } else { nil }
    }
}

/// Asks before a delete that can't be undone: a title, what will be lost, why the last attempt failed if it did,
/// then Cancel and Delete. The buttons sit side by side, or stacked with Delete on top when they don't fit (large
/// text, long translations). Both are plain buttons, so VoiceOver and Voice Control reach them like any other.
/// Present it with `.deleteConfirmation(isPresented:…)`, or place it in a sheet or popover of your own.
public struct DeleteConfirmation: View {
    private let title: String
    private let message: String
    private let phase: DeletePhase
    private let onCancel: () -> Void
    private let onDelete: () -> Void
    @Environment(\.theme) private var theme

    /// - Parameters:
    ///   - title: The question, already localized ("Delete this note?").
    ///   - message: What will be lost, already localized.
    ///   - phase: Where the delete stands.
    ///   - onCancel: Runs on Cancel.
    ///   - onDelete: Runs on Delete; start the delete and move `phase` to `.deleting`.
    public init(title: String, message: String, phase: DeletePhase = .asking, onCancel: @escaping () -> Void, onDelete: @escaping () -> Void) {
        self.title = title
        self.message = message
        self.phase = phase
        self.onCancel = onCancel
        self.onDelete = onDelete
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.m) {
            Text(title)
                .themeFont(.title)
                .foregroundStyle(theme.colors.textPrimary)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .themeFont(.body)
                .foregroundStyle(theme.colors.textSecondary)
            if let error = phase.error {
                Label {
                    Text(error).themeFont(.callout)
                } icon: {
                    Image(systemName: "exclamationmark.circle.fill").accessibilityHidden(true)
                }
                .foregroundStyle(theme.colors.danger)
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: theme.spacing.m) {
                    Spacer(minLength: 0)
                    cancelButton(fillsWidth: false)
                    deleteButton(fillsWidth: false)
                }
                VStack(spacing: theme.spacing.s) {
                    deleteButton(fillsWidth: true)
                    cancelButton(fillsWidth: true)
                }
            }
            .padding(.top, theme.spacing.s)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cancelButton(fillsWidth: Bool) -> some View {
        ActionButton(Text("Cancel", bundle: .module, comment: "Button in a delete confirmation that closes it and keeps the item. Short, under 16 characters."), kind: .secondary, fillsWidth: fillsWidth, action: onCancel)
            .disabled(!phase.canCancel)
    }

    private func deleteButton(fillsWidth: Bool) -> some View {
        ActionButton(Text("Delete", bundle: .module, comment: "Button in a delete confirmation that deletes the item for good. Short, under 16 characters."), kind: .destructive, isLoading: phase.isDeleting, fillsWidth: fillsWidth, action: onDelete)
    }
}

public extension View {
    /// Presents a `DeleteConfirmation` in a sheet sized to it. While `phase` is `.deleting` the sheet can't be
    /// dismissed; close it by setting `isPresented` to false when the delete finishes.
    /// - Parameters:
    ///   - isPresented: Whether the confirmation shows. Cancel sets it to false.
    ///   - title: The question, already localized ("Delete this note?").
    ///   - message: What will be lost, already localized.
    ///   - phase: Where the delete stands.
    ///   - onDelete: Runs on Delete.
    func deleteConfirmation(isPresented: Binding<Bool>, title: String, message: String, phase: DeletePhase, onDelete: @escaping () -> Void) -> some View {
        sheet(isPresented: isPresented) {
            DeleteConfirmationSheet(title: title, message: message, phase: phase, onCancel: { isPresented.wrappedValue = false }, onDelete: onDelete)
        }
    }
}

private struct DeleteConfirmationSheet: View {
    let title: String
    let message: String
    let phase: DeletePhase
    let onCancel: () -> Void
    let onDelete: () -> Void
    @State private var height: CGFloat = 0
    @Environment(\.theme) private var theme

    /// The sheet is as tall as the confirmation; when that's taller than the screen (the largest text sizes) the
    /// system stops it at full height and the confirmation scrolls.
    var body: some View {
        ScrollView {
            DeleteConfirmation(title: title, message: message, phase: phase, onCancel: onCancel, onDelete: onDelete)
                .padding(theme.spacing.xl)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents(height > 0 ? [.height(height)] : [.medium])
        .presentationBackground(theme.colors.surface)
        .interactiveDismissDisabled(phase.isDeleting)
    }
}
