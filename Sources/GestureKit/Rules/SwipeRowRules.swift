import CoreGraphics

/// The swipe-to-delete row's rules: where the row sits while dragged and where it comes to rest. Offsets are how far
/// the row has moved toward the leading edge, uncovering Delete on its trailing side.
public enum SwipeRowRules {
    /// Where a released row comes to rest.
    public enum Rest: Sendable, Equatable {
        /// Back in place.
        case closed
        /// Parked with Delete showing.
        case revealed
        /// Carried all the way: the row is deleted.
        case deleted
    }

    /// Past this share of the row, letting go deletes.
    public static let fullFraction: CGFloat = 0.55 // values: the full-swipe threshold is behaviour, from TIL

    /// Letting go never deletes before the row has moved this many times the width of Delete, so a narrow row still
    /// has a place to stop on it.
    public static let fullRevealMultiple: CGFloat = 1.5 // values: the full-swipe threshold is behaviour, from TIL

    /// Seconds of release speed that count toward where the row comes to rest, like a scroll view's fast
    /// deceleration. A flick opens or closes the row; it never deletes on its own.
    public static let projection: CGFloat = 0.1 // values: momentum is behaviour, a scroll view's fast deceleration

    /// How far a row `width` wide, whose Delete is `reveal` wide, has to be swiped for letting go to delete.
    public static func fullThreshold(width: CGFloat, reveal: CGFloat) -> CGFloat {
        max(width * fullFraction, reveal * fullRevealMultiple)
    }

    /// Whether letting go at `offset` deletes.
    public static func isPastFull(offset: CGFloat, width: CGFloat, reveal: CGFloat) -> Bool {
        width > 0 && offset > fullThreshold(width: width, reveal: reveal)
    }

    /// Where the row sits when a drag that started at `start` has travelled `travel` points toward the leading edge:
    /// with the finger, up to the full width, and resisting when pulled past closed.
    public static func offset(start: CGFloat, travel: CGFloat, width: CGFloat) -> CGFloat {
        let followed = start + travel
        return followed < 0 ? RubberBand.standard.offset(for: followed) : min(followed, width)
    }

    /// Where a row released at `offset`, moving toward the leading edge at `velocity` points per second, comes to
    /// rest.
    public static func rest(offset: CGFloat, velocity: CGFloat, width: CGFloat, reveal: CGFloat) -> Rest {
        if isPastFull(offset: offset, width: width, reveal: reveal) { return .deleted }
        return offset + velocity * projection > reveal / 2 ? .revealed : .closed
    }

    /// The offset a row rests at.
    public static func offset(at rest: Rest, width: CGFloat, reveal: CGFloat) -> CGFloat {
        switch rest {
        case .closed: 0
        case .revealed: reveal
        case .deleted: width
        }
    }
}
