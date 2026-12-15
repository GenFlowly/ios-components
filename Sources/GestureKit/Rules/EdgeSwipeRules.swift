import CoreGraphics

/// The edge swipe's rules: where it has to start, which way it has to head, and when it goes through. Distances are
/// measured toward the trailing edge, so they read the same in a right-to-left layout.
public enum EdgeSwipeRules {
    /// The strip along the leading edge of the window where an edge swipe has to start. Pagers and rows leave
    /// touches that start here alone.
    public static let strip: CGFloat = 24 // values: the edge strip is behaviour, as wide as the system's own back-swipe area

    /// Released past 30% of the width, or flicked faster than 500 points a second, the swipe goes through.
    public static let commit = SwipeCommit(fraction: 0.3, speed: 500) // values: commit thresholds are behaviour, matched to the system's back swipe

    /// Whether a touch `x` points from the left of a window `width` wide starts in the strip: on the left, or on the
    /// right in a right-to-left layout.
    public static func startsInStrip(x: CGFloat, width: CGFloat, isRightToLeft: Bool) -> Bool {
        isRightToLeft ? x >= width - strip : x <= strip
    }

    /// Whether a pan moving at `velocity` (UIKit's, positive right and down) is an edge swipe: heading away from the
    /// leading edge faster than it moves up or down.
    public static func begins(velocity: CGPoint, isRightToLeft: Bool) -> Bool {
        trailingward(velocity.x, isRightToLeft: isRightToLeft) > abs(velocity.y)
    }

    /// How far a swipe that has moved `translation` points toward the trailing edge has travelled; never negative.
    public static func travel(translation: CGFloat) -> CGFloat {
        max(0, translation)
    }

    /// Whether a swipe released after `translation` points toward the trailing edge, moving that way at `velocity`
    /// points per second, across a view `width` wide, goes through.
    public static func commits(translation: CGFloat, velocity: CGFloat, width: CGFloat) -> Bool {
        commit.commits(travel: travel(translation: translation), velocity: velocity, extent: width)
    }
}
