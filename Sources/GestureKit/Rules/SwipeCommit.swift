import CoreGraphics

/// When a released swipe goes through: carried past a share of the distance it can travel, or flicked faster than a
/// set speed the way it travelled. Distances and speeds are measured along the swipe's own direction, so a swipe
/// that came back reads as negative.
public struct SwipeCommit: Sendable, Equatable {
    /// The share of the travel past which a slow release still goes through.
    public let fraction: CGFloat
    /// The speed, in points per second, past which a flick goes through however short it was.
    public let speed: CGFloat

    public init(fraction: CGFloat, speed: CGFloat) {
        self.fraction = fraction
        self.speed = speed
    }

    /// Whether a swipe released `travel` points along, moving at `velocity` points per second, out of `extent`
    /// points it could travel, goes through.
    public func commits(travel: CGFloat, velocity: CGFloat, extent: CGFloat) -> Bool {
        travel > extent * fraction || (travel > 0 && velocity > speed)
    }
}

/// How a view resists being pulled past the end of its travel: it moves a share of the finger's distance, and never
/// further than a limit.
public struct RubberBand: Sendable, Equatable {
    /// The share of the finger's distance the view follows.
    public let factor: CGFloat
    /// The furthest the view goes, in points.
    public let limit: CGFloat

    public init(factor: CGFloat, limit: CGFloat) {
        self.factor = factor
        self.limit = limit
    }

    /// The pager's and the row's: a third of the finger's distance, up to 64 points.
    public static let standard = RubberBand(factor: 0.3, limit: 64) // values: resistance is behaviour, matched to the apps' pagers

    /// Where the view sits when the finger has pulled it `distance` points past the end, either way.
    public func offset(for distance: CGFloat) -> CGFloat {
        let resisted = min(abs(distance) * factor, limit)
        return distance < 0 ? -resisted : resisted
    }
}

/// Turns a horizontal UIKit measure (points or points per second, positive to the right) into one measured toward
/// the trailing edge, which is the left in a right-to-left layout.
func trailingward(_ value: CGFloat, isRightToLeft: Bool) -> CGFloat {
    isRightToLeft ? -value : value
}
