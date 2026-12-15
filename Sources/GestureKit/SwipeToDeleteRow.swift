import DesignKit
import SwiftUI

/// A row that a short swipe toward the leading edge parks on a Delete button, and a long swipe deletes. Crossing the
/// point where letting go deletes taps the hand; opening one row closes the others. The row's content is the app's;
/// the row gives it padding, a 44 pt minimum height and the theme's surface.
///
/// Rows inside a pager give way to it, and a swipe in from the leading edge strip goes to the edge swipe.
public struct SwipeToDeleteRow<ID: Hashable, Content: View, MenuItems: View>: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection

    private let id: ID
    @Binding private var openRow: ID?
    private let alternatives: Set<SwipeToDeleteAlternative>
    private let onDelete: () -> Void
    private let menuItems: MenuItems
    private let content: Content
    private var pose: CGFloat?

    @State private var position = SwipeRowLayout.Position.closed
    @State private var drag = SwipeRowDrag()
    @State private var width: CGFloat = 0
    @State private var reveal: CGFloat = 0

    /// - Parameters:
    ///   - id: The row's identity, matched against `openRow`.
    ///   - openRow: The row swiped open, if any. Opening one closes the others; setting it opens that row.
    ///   - alternatives: At least one other way to delete, put in place here.
    ///   - onDelete: Deletes the row's item; the app removes the row.
    ///   - menuItems: More items for the row's context menu, after Delete.
    ///   - content: What the row shows.
    public init(
        id: ID,
        openRow: Binding<ID?>,
        alternatives first: SwipeToDeleteAlternative,
        _ more: SwipeToDeleteAlternative...,
        onDelete: @escaping () -> Void,
        @ViewBuilder menuItems: () -> MenuItems,
        @ViewBuilder content: () -> Content
    ) {
        self.init(id: id, openRow: openRow, alternatives: Set([first] + more), onDelete: onDelete, menuItems: menuItems(), content: content())
    }

    init(id: ID, openRow: Binding<ID?>, alternatives: Set<SwipeToDeleteAlternative>, onDelete: @escaping () -> Void, menuItems: MenuItems, content: Content) {
        self.id = id
        _openRow = openRow
        self.alternatives = alternatives
        self.onDelete = onDelete
        self.menuItems = menuItems
        self.content = content
        _position = State(initialValue: openRow.wrappedValue == id ? .revealed : .closed)
    }

    /// The row held part-way through a swipe, `share` of its width toward the leading edge. For screenshot
    /// comparisons.
    @_spi(Snapshots) public func posed(share: CGFloat) -> Self {
        var copy = self
        copy.pose = share
        return copy
    }

    private var offset: CGFloat {
        SwipeRowLayout.offset(for: position, width: width, reveal: reveal)
    }

    private var isOpen: Bool { position != .closed }
    private var isPastFull: Bool { SwipeRowRules.isPastFull(offset: offset, width: width, reveal: reveal) }

    public var body: some View {
        SwipeRowLayout(position: pose.map(SwipeRowLayout.Position.share) ?? position) {
            theme.colors.danger
            deleteButton
            row
        }
        .clipped()
        .contentShape(.rect)
        .gesture(GesturePanRecognizer(rank: .row, isRightToLeft: layoutDirection == .rightToLeft, onEvent: handle))
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .sensoryFeedback(.impact(weight: .medium), trigger: isPastFull) { _, now in now }
        .modifier(RowMenu(isOn: alternatives.contains(.contextMenuItem), delete: onDelete, more: menuItems))
        .onChange(of: openRow) { _, open in
            if open == id, !isOpen {
                settle(at: .revealed)
            } else if open != id, isOpen {
                settle(at: .closed)
            }
        }
    }

    private var row: some View {
        HStack(spacing: theme.spacing.m) {
            content
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityActions {
                    if alternatives.contains(.voiceOverAction) {
                        Button(action: onDelete) { Strings.delete }
                    }
                }
            if alternatives.contains(.button) {
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .themeFont(.headline)
                        .foregroundStyle(theme.colors.danger)
                        .frame(minWidth: 44, minHeight: 44) // values: the 44 pt minimum tap target
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Strings.delete)
            }
        }
        .padding(.horizontal, theme.spacing.l)
        .padding(.vertical, theme.spacing.m)
        .frame(minHeight: 44) // values: the 44 pt minimum tap target
        .background(theme.colors.surface)
        .overlay {
            if isOpen {
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture { settle(at: .closed) }
                    .accessibilityHidden(true)
            }
        }
    }

    private var deleteButton: some View {
        Button(action: onDelete) {
            VStack(spacing: theme.spacing.xs) {
                Image(systemName: "trash")
                    .themeFont(.headline)
                Strings.delete
                    .themeFont(.label)
                    .lineLimit(1)
                    .fixedSize()
            }
            .foregroundStyle(theme.colors.onDanger)
            .padding(.horizontal, theme.spacing.l)
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { reveal = $0 }
        .accessibilityHidden(!isOpen)
    }

    private func handle(_ event: PanEvent) {
        switch event.phase {
        case .changed:
            if !drag.isDragging { openRow = id }
            position = .dragged(drag.move(event.translation, from: offset, width: width))
        case .ended, .cancelled:
            settle(at: drag.release(at: offset, velocity: event.velocity, width: width, reveal: reveal, cancelled: event.phase == .cancelled))
        }
    }

    private func settle(at rest: SwipeRowRules.Rest) {
        let target: SwipeRowLayout.Position = switch rest {
        case .closed: .closed
        case .revealed: .revealed
        case .deleted: .deleted
        }
        if rest == .closed, openRow == id { openRow = nil }
        let finish = rest == .deleted ? onDelete : {}
        if reduceMotion {
            position = target
            finish()
        } else {
            withAnimation(.snappy(duration: 0.25), completionCriteria: .logicallyComplete) {
                position = target
            } completion: {
                finish()
            }
        }
    }
}

public extension SwipeToDeleteRow where MenuItems == EmptyView {
    /// A row whose context menu, if it has one, holds only Delete.
    init(
        id: ID,
        openRow: Binding<ID?>,
        alternatives first: SwipeToDeleteAlternative,
        _ more: SwipeToDeleteAlternative...,
        onDelete: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.init(id: id, openRow: openRow, alternatives: Set([first] + more), onDelete: onDelete, menuItems: EmptyView(), content: content())
    }
}

/// The row over its Delete button. The row moves toward the leading edge by the offset; the danger fill covers what
/// it uncovers, and the button sits at the trailing end until letting go would delete, when it jumps to the row's
/// edge. Placement runs leading to trailing, and SwiftUI mirrors it in a right-to-left layout.
struct SwipeRowLayout: Layout {
    enum Position: Equatable {
        case closed
        /// Parked on Delete, as wide as the button.
        case revealed
        /// Following the finger, this many points in.
        case dragged(CGFloat)
        /// Held this share of the width in.
        case share(CGFloat)
        /// Carried all the way.
        case deleted
    }

    var position: Position

    /// Subviews: the fill, the Delete button, the row.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let row = subviews.last else { return .zero }
        let size = row.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
        return CGSize(width: proposal.width ?? size.width, height: size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 3 else { return }
        let width = bounds.width
        let height = bounds.height
        let reveal = subviews[1].sizeThatFits(ProposedViewSize(width: nil, height: height)).width
        let offset = Self.offset(for: position, width: width, reveal: reveal)
        subviews[0].place(at: CGPoint(x: bounds.maxX - max(offset, 0), y: bounds.minY), anchor: .topLeading, proposal: ProposedViewSize(width: max(offset, 0), height: height))
        let buttonX = SwipeRowRules.isPastFull(offset: offset, width: width, reveal: reveal) ? bounds.maxX - offset : bounds.maxX - max(offset, reveal)
        subviews[1].place(at: CGPoint(x: buttonX, y: bounds.minY), anchor: .topLeading, proposal: ProposedViewSize(width: reveal, height: height))
        subviews[2].place(at: CGPoint(x: bounds.minX - offset, y: bounds.minY), anchor: .topLeading, proposal: ProposedViewSize(width: width, height: height))
    }

    static func offset(for position: Position, width: CGFloat, reveal: CGFloat) -> CGFloat {
        switch position {
        case .closed: 0
        case .revealed: reveal
        case let .dragged(offset): offset
        case let .share(share): share * width
        case .deleted: width
        }
    }
}

private struct RowMenu<More: View>: ViewModifier {
    let isOn: Bool
    let delete: () -> Void
    let more: More

    func body(content: Content) -> some View {
        if isOn {
            content.contextMenu {
                Button(role: .destructive, action: delete) {
                    Label { Strings.delete } icon: { Image(systemName: "trash") }
                }
                more
            }
        } else {
            content
        }
    }
}
