import CoreGraphics

/// A pager's swipe in progress: the item coming in, and how far the item on show has moved, as a share of a page
/// toward the trailing edge.
struct PagerDrag: Equatable {
    var progress: CGFloat = 0
    var neighbor: Int?
    private(set) var isDragging = false

    /// Follows the finger, `translation` points toward the trailing edge, over the item at `current` of `count`.
    /// Returns true on the first move of a swipe.
    mutating func move(_ translation: CGFloat, current: Int, count: Int, page: CGFloat) -> Bool {
        let began = !isDragging
        isDragging = true
        neighbor = PagerRules.neighbor(of: current, count: count, side: PagerRules.side(forDrag: translation))
        progress = PagerRules.offset(forDrag: translation, page: page, hasNeighbor: neighbor != nil) / page
        return began
    }

    /// Lets go at `velocity` points per second toward the trailing edge. Returns the item the pager moves to, or nil
    /// when it settles back.
    mutating func release(velocity: CGFloat, page: CGFloat, cancelled: Bool) -> Int? {
        isDragging = false
        guard !cancelled, let neighbor, PagerRules.commits(dx: progress * page, velocity: velocity, page: page) else { return nil }
        return neighbor
    }

    /// Starts paging to `target` without a swipe: it waits beside the item on show.
    mutating func bringIn(_ target: Int) {
        neighbor = target
        progress = 0
    }

    /// Where the item on show lands, as a share of a page, when the pager moves from `current` to `target` (or
    /// settles back, for nil).
    static func landing(from current: Int, to target: Int?) -> CGFloat {
        PagerRules.landing(for: target.map { $0 > current ? .next : .previous })
    }
}

/// A row's swipe in progress.
struct SwipeRowDrag: Equatable {
    /// Where the row sat when the swipe started.
    private(set) var start: CGFloat = 0
    private(set) var isDragging = false

    /// Where the row sits once the finger has moved `translation` points toward the trailing edge. The first move
    /// of a swipe starts from `offset`, where the row sits now.
    mutating func move(_ translation: CGFloat, from offset: CGFloat, width: CGFloat) -> CGFloat {
        if !isDragging {
            start = offset
            isDragging = true
        }
        return SwipeRowRules.offset(start: start, travel: -translation, width: width)
    }

    /// Lets go at `offset`, moving at `velocity` points per second toward the trailing edge. A cancelled swipe goes
    /// back to where it started.
    mutating func release(at offset: CGFloat, velocity: CGFloat, width: CGFloat, reveal: CGFloat, cancelled: Bool) -> SwipeRowRules.Rest {
        isDragging = false
        if cancelled { return start > 0 ? .revealed : .closed }
        return SwipeRowRules.rest(offset: offset, velocity: -velocity, width: width, reveal: reveal)
    }
}

extension EdgeSwipeRules {
    /// What an edge swipe reports for a moment of its pan.
    static func phase(for event: PanEvent) -> EdgeSwipePhase {
        switch event.phase {
        case .changed:
            .moved(travel(translation: event.translation))
        case .ended:
            .ended(committed: commits(translation: event.translation, velocity: event.velocity, width: event.width))
        case .cancelled:
            .ended(committed: false)
        }
    }
}
