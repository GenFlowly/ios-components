import CoreGraphics
import Foundation

/// The pager's rules: which drags it takes, which item a drag brings in, where the item on show sits, and when a
/// release moves to the next one. `dx` is measured toward the trailing edge, so a drag toward the leading edge (left
/// in English) brings in the next item.
public enum PagerRules {
    /// The item a drag brings in.
    public enum Side: Sendable, Equatable {
        case previous, next
    }

    /// A drag has to be this many times more sideways than vertical to page, so vertical scrolling keeps diagonal
    /// drags.
    public static let lockRatio: CGFloat = 1.5 // values: direction lock is behaviour, tuned in the apps

    /// A touch held this long before it moves is selecting text or opening a menu, not paging.
    public static let holdLimit: TimeInterval = 0.4 // values: hold limit is behaviour, under the system's long press

    /// Released past half a page, or flicked faster than 500 points a second toward the incoming item, it moves.
    public static let commit = SwipeCommit(fraction: 0.5, speed: 500) // values: commit thresholds are behaviour, tuned in the apps

    /// How long the label stays after the finger lifts.
    public static let labelLinger: Duration = .seconds(1) // values: timing is behaviour, long enough to read the label

    /// Whether a pan moving at `velocity` is clearly sideways.
    public static func isSideways(_ velocity: CGPoint) -> Bool {
        abs(velocity.x) > abs(velocity.y) * lockRatio
    }

    /// The side a drag of `dx` brings in.
    public static func side(forDrag dx: CGFloat) -> Side {
        dx < 0 ? .next : .previous
    }

    /// The index on `side` of `index`, among `count` items, if there is one.
    public static func neighbor(of index: Int, count: Int, side: Side) -> Int? {
        let target = index + (side == .next ? 1 : -1)
        return (0..<count).contains(target) ? target : nil
    }

    /// Where the item on show sits for a drag of `dx`: with the finger, up to a page either way, or held back by the
    /// rubber band when there is nothing on that side.
    public static func offset(forDrag dx: CGFloat, page: CGFloat, hasNeighbor: Bool) -> CGFloat {
        hasNeighbor ? min(max(dx, -page), page) : RubberBand.standard.offset(for: dx)
    }

    /// Whether the item on show, released `dx` points along and moving at `velocity` points per second toward the
    /// trailing edge, gives way to its neighbour.
    public static func commits(dx: CGFloat, velocity: CGFloat, page: CGFloat) -> Bool {
        commit.commits(travel: abs(dx), velocity: dx < 0 ? -velocity : velocity, extent: page)
    }

    /// Where the item on show comes to rest, as a share of a page: a page toward the leading edge when the next item
    /// comes in, toward the trailing edge for the previous one, or back in place.
    public static func landing(for side: Side?) -> CGFloat {
        switch side {
        case .next: -1
        case .previous: 1
        case nil: 0
        }
    }

    /// How far to move a label `frame` (in the scroll view's space) down from the top of an item `pageHeight` tall so
    /// it sits in the middle of the part of the item a `viewport` tall scroll view shows. Outside a scroll view it
    /// stays at the top.
    static func labelOffset(frame: CGRect, viewport: CGFloat?, pageHeight: CGFloat) -> CGFloat {
        guard let viewport, pageHeight > frame.height else { return 0 }
        let visibleTop = max(frame.minY, 0)
        let visibleBottom = min(frame.minY + pageHeight, viewport)
        let centred = (visibleTop + visibleBottom - frame.height) / 2 - frame.minY
        return min(max(centred, 0), pageHeight - frame.height)
    }
}
