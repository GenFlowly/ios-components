import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

/// Which of GestureKit's gestures a touch goes to. The order is set here and nowhere else: the edge swipe in its
/// strip, then the pager, then rows. Scroll views wait for the edge swipe, and a nested horizontal scroll view waits
/// for the pager and rows, since it takes sideways drags even with nothing to scroll.
///
/// The gestures are UIKit pans, not SwiftUI `DragGesture`s: a child's `DragGesture` wins over its parent's and over
/// the edge swipe, so content inside these gestures must never add one without checking
/// `EdgeSwipeRules.startsInStrip` first.
enum GestureRank: Int, Comparable, Sendable {
    case edgeSwipe, pager, row

    static func < (lhs: GestureRank, rhs: GestureRank) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// The arbitration rules as plain decisions, so they can be tested without touches.
enum Arbitration {
    /// Whether a gesture of `rank` waits for one of `other` to fail before it begins.
    static func waits(_ rank: GestureRank, for other: GestureRank) -> Bool {
        other < rank
    }

    /// Whether a touch that started `x` points from the left of a window `width` wide may go to a gesture of
    /// `rank`: the strip belongs to the edge swipe.
    static func receives(_ rank: GestureRank, x: CGFloat, width: CGFloat, isRightToLeft: Bool) -> Bool {
        rank == .edgeSwipe || !EdgeSwipeRules.startsInStrip(x: x, width: width, isRightToLeft: isRightToLeft)
    }

    /// Whether a gesture of `rank` begins for a pan moving at `velocity` (UIKit's) after the finger was held
    /// `held` seconds, when the content under the finger does or doesn't claim the drag.
    static func begins(_ rank: GestureRank, velocity: CGPoint, isRightToLeft: Bool, held: TimeInterval, contentClaims: Bool) -> Bool {
        switch rank {
        case .edgeSwipe:
            EdgeSwipeRules.begins(velocity: velocity, isRightToLeft: isRightToLeft)
        case .pager, .row:
            PagerRules.isSideways(velocity) && held < PagerRules.holdLimit && !contentClaims
        }
    }

    /// Whether a scroll view `contentHeight` tall in `boundsHeight` scrolls only sideways, so it must wait for the
    /// pager and rows.
    static func isHorizontalScroller(contentHeight: CGFloat, boundsHeight: CGFloat) -> Bool {
        contentHeight <= boundsHeight + 1
    }

    /// Whether a scroll view at `offsetX`, with `contentWidth` in `boundsWidth`, can still scroll the way the finger
    /// drags, and so keeps the drag.
    static func scrollerKeepsDrag(offsetX: CGFloat, contentWidth: CGFloat, boundsWidth: CGFloat, draggingLeft: Bool) -> Bool {
        let maxOffset = contentWidth - boundsWidth
        guard maxOffset > 1 else { return false }
        return draggingLeft ? offsetX < maxOffset - 1 : offsetX > 1
    }
}

/// The pan behind each GestureKit gesture.
class GesturePan: UIPanGestureRecognizer {
    let rank: GestureRank
    var isRightToLeft = false

    init(rank: GestureRank) {
        self.rank = rank
        super.init(target: nil, action: nil)
        maximumNumberOfTouches = 1
    }
}

/// The edge swipe's pan. It fails as soon as a touch starts outside the strip, so nothing waits on it there. Not
/// `UIScreenEdgePanGestureRecognizer`, which needs edge information that only real touch hardware attaches to a
/// touch, and so never fires in the simulator or under UI tests.
final class EdgeSwipePan: GesturePan {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesBegan(touches, with: event)
        if !Self.startsInStrip(touches.first, isRightToLeft: isRightToLeft) {
            state = .failed
        }
    }

    /// Whether `touch` started in the strip along the leading edge of its window.
    static func startsInStrip(_ touch: UITouch?, isRightToLeft: Bool) -> Bool {
        guard let touch, let window = touch.window else { return false }
        return EdgeSwipeRules.startsInStrip(x: touch.location(in: nil).x, width: window.bounds.width, isRightToLeft: isRightToLeft)
    }
}

/// The delegate of every GestureKit pan, applying `Arbitration`.
final class GestureArbiter: NSObject, UIGestureRecognizerDelegate {
    private var touchedView: UIView?
    private var touchTime: TimeInterval = 0

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let pan = gestureRecognizer as? GesturePan else { return true }
        touchedView = touch.view
        touchTime = touch.timestamp
        guard let window = touch.window else { return true }
        return Arbitration.receives(pan.rank, x: touch.location(in: nil).x, width: window.bounds.width, isRightToLeft: pan.isRightToLeft)
    }

    func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? GesturePan else { return true }
        let velocity = pan.velocity(in: pan.view)
        return Arbitration.begins(
            pan.rank,
            velocity: velocity,
            isRightToLeft: pan.isRightToLeft,
            held: ProcessInfo.processInfo.systemUptime - touchTime,
            contentClaims: pan.rank != .edgeSwipe && Self.contentClaimsDrag(from: touchedView, draggingLeft: velocity.x < 0)
        )
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRequireFailureOf other: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? GesturePan, let other = other as? GesturePan else { return false }
        return Arbitration.waits(pan.rank, for: other.rank)
    }

    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
        guard let pan = gestureRecognizer as? GesturePan, other is UIPanGestureRecognizer, !(other is GesturePan) else { return false }
        if pan.rank == .edgeSwipe { return true }
        guard let scroller = other.view as? UIScrollView else { return false }
        return Arbitration.isHorizontalScroller(contentHeight: scroller.contentSize.height, boundsHeight: scroller.bounds.height)
    }

    /// Whether the content under the finger, from `view` up, keeps the drag: selected text keeps its handles, and a
    /// table or code block keeps the drag while it can still scroll that way.
    static func contentClaimsDrag(from view: UIView?, draggingLeft: Bool) -> Bool {
        var view = view
        while let current = view {
            if let text = current as? UITextView, text.selectedRange.length > 0 { return true }
            if let scroller = current as? UIScrollView, scroller.isScrollEnabled,
               Arbitration.scrollerKeepsDrag(offsetX: scroller.contentOffset.x, contentWidth: scroller.contentSize.width, boundsWidth: scroller.bounds.width, draggingLeft: draggingLeft) {
                return true
            }
            view = current.superview
        }
        return false
    }
}

/// One moment of a GestureKit pan, measured toward the trailing edge.
struct PanEvent: Sendable, Equatable {
    enum Phase: Sendable, Equatable {
        case changed, ended, cancelled
    }

    let phase: Phase
    /// Points moved toward the trailing edge since the pan began.
    let translation: CGFloat
    /// Points per second toward the trailing edge; zero once cancelled.
    let velocity: CGFloat
    /// The width of the view the pan is on.
    let width: CGFloat
}

/// A GestureKit pan as a SwiftUI gesture. It attaches to the hosting view, and SwiftUI only hands it touches where
/// the view it's on is hit-testable: give that view a `contentShape`.
struct GesturePanRecognizer: UIGestureRecognizerRepresentable {
    let rank: GestureRank
    var isEnabled = true
    /// From the view's `layoutDirection`: the leading edge is on the right.
    var isRightToLeft = false
    let onEvent: (PanEvent) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> GestureArbiter {
        GestureArbiter()
    }

    func makeUIGestureRecognizer(context: Context) -> GesturePan {
        let pan = rank == .edgeSwipe ? EdgeSwipePan(rank: rank) : GesturePan(rank: rank)
        pan.delegate = context.coordinator
        return pan
    }

    func updateUIGestureRecognizer(_ pan: GesturePan, context: Context) {
        pan.isEnabled = isEnabled
        pan.isRightToLeft = isRightToLeft
    }

    func handleUIGestureRecognizerAction(_ pan: GesturePan, context: Context) {
        let view = pan.view
        let event = Self.event(
            state: pan.state,
            translation: pan.translation(in: view).x,
            velocity: pan.velocity(in: view).x,
            width: view?.bounds.width ?? 0,
            isRightToLeft: pan.isRightToLeft
        )
        if let event { onEvent(event) }
    }

    /// What a pan in `state` reports, from UIKit's horizontal translation and velocity; nothing for a pan that
    /// hasn't begun.
    static func event(state: UIGestureRecognizer.State, translation: CGFloat, velocity: CGFloat, width: CGFloat, isRightToLeft: Bool) -> PanEvent? {
        let phase: PanEvent.Phase
        switch state {
        case .began, .changed: phase = .changed
        case .ended: phase = .ended
        case .cancelled, .failed: phase = .cancelled
        default: return nil
        }
        return PanEvent(
            phase: phase,
            translation: trailingward(translation, isRightToLeft: isRightToLeft),
            velocity: phase == .cancelled ? 0 : trailingward(velocity, isRightToLeft: isRightToLeft),
            width: width
        )
    }
}
