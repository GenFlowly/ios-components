import DesignKit
import SwiftUI

/// Items shown one at a time, paged with a sideways drag. The neighbour follows the finger in from the side, a
/// label names the item while the swipe lasts, and at either end the pager resists like a rubber band. It takes its
/// height from the item on show, so it sits in a scrolling page; vertical drags stay with the scroll view. While a
/// swipe brings in an item of another height, the pager's height moves toward it in step, and whatever doesn't fit
/// yet is cut off at the pager's bottom edge rather than drawn over what sits below.
///
/// A swipe in from the leading edge strip goes to the edge swipe, not the pager. Content that scrolls sideways
/// keeps the drag while it can still scroll that way, and selected text keeps it too.
public struct Pager<Item: Identifiable, Content: View>: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.layoutDirection) private var layoutDirection

    private let items: [Item]
    @Binding private var selection: Item.ID
    private let alternatives: Set<PagerAlternative>
    private let label: (Item) -> Text
    private let content: (Item) -> Content
    private var pose: CGFloat?

    @State private var drag = PagerDrag()
    @State private var isLabelShown = false
    @State private var lingers = 0
    @State private var commits = 0
    @State private var width: CGFloat = 0
    @State private var height: CGFloat = 0

    /// - Parameters:
    ///   - items: What to page between, in order.
    ///   - selection: The item on show.
    ///   - alternatives: At least one other way to page, put in place here.
    ///   - label: The item's name, shown in the label while swiping.
    ///   - content: One item's view.
    public init(
        _ items: [Item],
        selection: Binding<Item.ID>,
        alternatives first: PagerAlternative,
        _ more: PagerAlternative...,
        label: @escaping (Item) -> Text,
        @ViewBuilder content: @escaping (Item) -> Content
    ) {
        self.items = items
        _selection = selection
        alternatives = Set([first] + more)
        self.label = label
        self.content = content
    }

    /// The pager held part-way through a swipe, `progress` of a page toward the trailing edge, with its label
    /// showing. For screenshot comparisons.
    @_spi(Snapshots) public func posed(progress: CGFloat) -> Self {
        var copy = self
        copy.pose = progress
        return copy
    }

    private var current: Int { items.firstIndex { $0.id == selection } ?? 0 }
    private var gap: CGFloat { theme.spacing.l }
    private var page: CGFloat { width + gap }

    private var shownNeighbor: Int? {
        guard let pose else { return drag.neighbor }
        return PagerRules.neighbor(of: current, count: items.count, side: PagerRules.side(forDrag: pose))
    }

    public var body: some View {
        if items.isEmpty {
            EmptyView()
        } else {
            VStack(spacing: theme.spacing.s) {
                pages
                if alternatives.contains(.buttons) {
                    controls
                }
            }
            .sensoryFeedback(.selection, trigger: commits)
            .task(id: lingers) {
                guard lingers > 0 else { return }
                try? await Task.sleep(for: PagerRules.labelLinger)
                guard !Task.isCancelled, !drag.isDragging else { return }
                withAnimation(reduceMotion ? nil : .easeOut) { isLabelShown = false }
            }
        }
    }

    private var pages: some View {
        let current = current
        let neighbor = shownNeighbor
        let shown = [current] + (neighbor.map { [$0] } ?? [])
        let side: PagerRules.Side? = neighbor.map { $0 > current ? .next : .previous }
        return PagerLayout(progress: pose ?? drag.progress, neighborSide: side, gap: gap) {
            ForEach(shown.map { items[$0] }) { item in
                let isCurrent = item.id == items[current].id
                content(item)
                    .overlay(alignment: .top) {
                        if isLabelShown || pose != nil {
                            PagerLabel(title: label(item), position: items.firstIndex { $0.id == item.id } ?? 0, count: items.count, pageHeight: height)
                                .transition(.opacity)
                        }
                    }
                    .allowsHitTesting(isCurrent)
                    .accessibilityHidden(!isCurrent)
                    .accessibilityActions {
                        if isCurrent && alternatives.contains(.voiceOverAction) {
                            if has(.previous) {
                                Button { go(.previous) } label: { Strings.previous }
                            }
                            if has(.next) {
                                Button { go(.next) } label: { Strings.next }
                            }
                        }
                    }
            }
        }
        .clipShape(PagerWindow(gap: gap, isCutting: neighbor != nil))
        .contentShape(.rect)
        .gesture(GesturePanRecognizer(rank: .pager, isEnabled: items.count > 1, isRightToLeft: layoutDirection == .rightToLeft, onEvent: handle))
        .modifier(PagerMenu(isOn: alternatives.contains(.contextMenuItems), hasPrevious: has(.previous), hasNext: has(.next), go: go))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
            width = size.width
            height = size.height
        }
    }

    private var controls: some View {
        HStack(spacing: theme.spacing.m) {
            arrow(.previous)
            Spacer(minLength: 0)
            Strings.position(current + 1, of: items.count)
                .themeFont(.caption)
                .foregroundStyle(theme.colors.textSecondary)
            Spacer(minLength: 0)
            arrow(.next)
        }
    }

    private func arrow(_ side: PagerRules.Side) -> some View {
        Button { go(side) } label: {
            Image(systemName: side == .next ? "chevron.forward" : "chevron.backward")
                .themeFont(.headline)
                .frame(minWidth: 44, minHeight: 44) // values: the 44 pt minimum tap target
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(has(side) ? theme.colors.primary : theme.colors.textSecondary)
        .disabled(!has(side))
        .accessibilityLabel(side == .next ? Strings.next : Strings.previous)
    }

    private func has(_ side: PagerRules.Side) -> Bool {
        PagerRules.neighbor(of: current, count: items.count, side: side) != nil
    }

    private func handle(_ event: PanEvent) {
        guard width > 0 else { return }
        switch event.phase {
        case .changed:
            if drag.move(event.translation, current: current, count: items.count, page: page) {
                withAnimation(reduceMotion ? nil : .easeOut) { isLabelShown = true }
            }
        case .ended, .cancelled:
            let target = drag.release(velocity: event.velocity, page: page, cancelled: event.phase == .cancelled)
            if target != nil { commits += 1 }
            settle(to: target)
        }
    }

    /// Pages without a swipe: the neighbour slides in as if swiped, or swaps in at once under Reduce Motion.
    private func go(_ side: PagerRules.Side) {
        guard !drag.isDragging, let target = PagerRules.neighbor(of: current, count: items.count, side: side) else { return }
        AccessibilityNotification.PageScrolled(Strings.positionText(target + 1, of: items.count)).post()
        if reduceMotion {
            selection = items[target].id
            return
        }
        drag.bringIn(target)
        Task { @MainActor in
            await Task.yield()
            settle(to: target)
        }
    }

    /// Slides the item on show to where it lands, then swaps in `target` (or keeps it, for nil).
    private func settle(to target: Int?) {
        let finish = {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                if let target { selection = items[target].id }
                drag = PagerDrag()
            }
            lingers += 1
        }
        if reduceMotion {
            finish()
        } else {
            withAnimation(.spring(duration: 0.26, bounce: 0), completionCriteria: .logicallyComplete) {
                drag.progress = PagerDrag.landing(from: current, to: target)
            } completion: {
                finish()
            }
        }
    }
}

/// The item on show, and the neighbour a swipe brings in beside it. The pager is as tall as the item on show at rest
/// and as the neighbour once it is all the way in, and in between its height moves in step with the swipe, so
/// nothing below it jumps when the swipe settles either way. Placement runs leading to trailing, and SwiftUI mirrors
/// it in a right-to-left layout.
struct PagerLayout: Layout {
    /// How far the item on show has moved, as a share of a page toward the trailing edge.
    var progress: CGFloat
    var neighborSide: PagerRules.Side?
    /// The space between two items while both show.
    var gap: CGFloat

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)) }
        guard let current = sizes.first else { return .zero }
        let height = Self.height(current: current.height, neighbor: sizes.dropFirst().first?.height, progress: progress)
        return CGSize(width: proposal.width ?? current.width, height: height)
    }

    /// How tall the pager is when the item on show, `current` tall, has moved `progress` of a page toward a
    /// neighbour `neighbor` tall.
    static func height(current: CGFloat, neighbor: CGFloat?, progress: CGFloat) -> CGFloat {
        guard let neighbor else { return current }
        return current + (neighbor - current) * min(abs(progress), 1)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let page = bounds.width + gap
        let shift = progress * page
        for (index, subview) in subviews.enumerated() {
            let base: CGFloat = index == 0 ? 0 : (neighborSide == .previous ? -page : page)
            subview.place(
                at: CGPoint(x: bounds.minX + shift + base, y: bounds.minY),
                anchor: .topLeading,
                proposal: ProposedViewSize(width: bounds.width, height: nil)
            )
        }
    }
}

/// What the pager shows of its items. While `isCutting`, two items are on screen and it cuts them off at the pager's
/// bottom edge, so the taller one doesn't run over what sits below. Elsewhere it leaves them a page of room, as far
/// as an item slides. It stays in place at rest, uncut, so the items keep their identity when a swipe starts.
struct PagerWindow: Shape {
    /// The space between two items while both show.
    var gap: CGFloat
    var isCutting: Bool

    func path(in rect: CGRect) -> Path {
        let room = rect.width + gap
        return Path(CGRect(x: rect.minX - room, y: rect.minY - room, width: rect.width + 2 * room, height: rect.height + (isCutting ? room : 2 * room)))
    }
}

/// The item's name and where it sits among the others, over the item while a swipe lasts. It keeps to the middle
/// of the part of the item on screen. VoiceOver hears the position from the alternatives instead.
private struct PagerLabel: View {
    @Environment(\.theme) private var theme
    let title: Text
    let position: Int
    let count: Int
    let pageHeight: CGFloat

    var body: some View {
        VStack(spacing: theme.spacing.s) {
            title
                .themeFont(.headline)
                .foregroundStyle(theme.colors.textPrimary)
                .lineLimit(1)
            if count > 1 {
                HStack(spacing: theme.spacing.xs) {
                    ForEach(0..<count, id: \.self) { index in
                        Circle()
                            .fill(index == position ? theme.colors.primary : theme.colors.textSecondary)
                            .frame(width: theme.spacing.s, height: theme.spacing.s)
                    }
                }
            }
        }
        .padding(.horizontal, theme.spacing.l)
        .padding(.vertical, theme.spacing.m)
        .background(theme.colors.surface, in: RoundedRectangle(cornerRadius: theme.radii.l))
        .overlay(RoundedRectangle(cornerRadius: theme.radii.l).strokeBorder(theme.colors.border))
        .padding(.top, theme.spacing.l)
        .visualEffect { [pageHeight] view, proxy in
            view.offset(y: PagerRules.labelOffset(frame: proxy.frame(in: .scrollView(axis: .vertical)), viewport: proxy.bounds(of: .scrollView(axis: .vertical))?.height, pageHeight: pageHeight))
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct PagerMenu: ViewModifier {
    let isOn: Bool
    let hasPrevious: Bool
    let hasNext: Bool
    let go: (PagerRules.Side) -> Void

    func body(content: Content) -> some View {
        if isOn {
            content.contextMenu {
                if hasPrevious {
                    Button { go(.previous) } label: { Label { Strings.previous } icon: { Image(systemName: "chevron.backward") } }
                }
                if hasNext {
                    Button { go(.next) } label: { Label { Strings.next } icon: { Image(systemName: "chevron.forward") } }
                }
            }
        } else {
            content
        }
    }
}
