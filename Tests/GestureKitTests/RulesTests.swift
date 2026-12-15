import CoreGraphics
import Testing
@testable import GestureKit

@Suite("Commit and rubber band")
struct CommitTests {
    private let rule = SwipeCommit(fraction: 0.3, speed: 500)

    @Test func goesThroughPastItsShareOfTheTravel() {
        #expect(rule.commits(travel: 121, velocity: 0, extent: 400))
        #expect(!rule.commits(travel: 120, velocity: 0, extent: 400))
    }

    @Test func aFlickTheWayItTravelledGoesThroughEarly() {
        #expect(rule.commits(travel: 10, velocity: 501, extent: 400))
        #expect(!rule.commits(travel: 10, velocity: 500, extent: 400))
        #expect(!rule.commits(travel: 0, velocity: 900, extent: 400))
        #expect(!rule.commits(travel: -40, velocity: 900, extent: 400))
    }

    @Test func keepsItsValues() {
        #expect(rule.fraction == 0.3)
        #expect(rule.speed == 500)
        #expect(rule == SwipeCommit(fraction: 0.3, speed: 500))
    }

    @Test func rubberBandFollowsAShareUpToItsLimit() {
        let band = RubberBand.standard
        #expect(band.factor == 0.3)
        #expect(band.limit == 64)
        #expect(band.offset(for: 100) == 30)
        #expect(band.offset(for: -100) == -30)
        #expect(band.offset(for: 1000) == 64)
        #expect(band.offset(for: -1000) == -64)
        #expect(band.offset(for: 0) == 0)
        #expect(RubberBand(factor: 0.5, limit: 10).offset(for: 8) == 4)
    }

    @Test func trailingwardFlipsInRightToLeft() {
        #expect(trailingward(30, isRightToLeft: false) == 30)
        #expect(trailingward(30, isRightToLeft: true) == -30)
    }
}

@Suite("Edge swipe rules")
struct EdgeSwipeRulesTests {
    @Test func startsOnlyInTheLeadingStrip() {
        #expect(EdgeSwipeRules.strip == 24)
        #expect(EdgeSwipeRules.startsInStrip(x: 0, width: 402, isRightToLeft: false))
        #expect(EdgeSwipeRules.startsInStrip(x: 24, width: 402, isRightToLeft: false))
        #expect(!EdgeSwipeRules.startsInStrip(x: 25, width: 402, isRightToLeft: false))
        #expect(EdgeSwipeRules.startsInStrip(x: 378, width: 402, isRightToLeft: true))
        #expect(!EdgeSwipeRules.startsInStrip(x: 377, width: 402, isRightToLeft: true))
        #expect(!EdgeSwipeRules.startsInStrip(x: 10, width: 402, isRightToLeft: true))
    }

    @Test func beginsHeadingAwayFromTheEdgeMoreThanUpOrDown() {
        #expect(EdgeSwipeRules.begins(velocity: CGPoint(x: 300, y: 100), isRightToLeft: false))
        #expect(!EdgeSwipeRules.begins(velocity: CGPoint(x: 100, y: 300), isRightToLeft: false))
        #expect(!EdgeSwipeRules.begins(velocity: CGPoint(x: -300, y: 0), isRightToLeft: false))
        #expect(EdgeSwipeRules.begins(velocity: CGPoint(x: -300, y: -100), isRightToLeft: true))
        #expect(!EdgeSwipeRules.begins(velocity: CGPoint(x: 300, y: 0), isRightToLeft: true))
    }

    @Test func travelNeverGoesNegative() {
        #expect(EdgeSwipeRules.travel(translation: 80) == 80)
        #expect(EdgeSwipeRules.travel(translation: -80) == 0)
    }

    @Test func goesThroughPastThirtyPercentOrOnAFlick() {
        #expect(EdgeSwipeRules.commits(translation: 140, velocity: 0, width: 402))
        #expect(!EdgeSwipeRules.commits(translation: 100, velocity: 0, width: 402))
        #expect(EdgeSwipeRules.commits(translation: 30, velocity: 900, width: 402))
        #expect(!EdgeSwipeRules.commits(translation: 30, velocity: 200, width: 402))
        #expect(!EdgeSwipeRules.commits(translation: 100, velocity: -600, width: 402))
        #expect(!EdgeSwipeRules.commits(translation: -200, velocity: 900, width: 402))
    }
}

@Suite("Pager rules")
struct PagerRulesTests {
    @Test func takesOnlyClearlySidewaysDrags() {
        #expect(PagerRules.isSideways(CGPoint(x: 400, y: 100)))
        #expect(PagerRules.isSideways(CGPoint(x: -400, y: 100)))
        #expect(!PagerRules.isSideways(CGPoint(x: 140, y: 100)))
        #expect(!PagerRules.isSideways(CGPoint(x: 0, y: 300)))
        #expect(PagerRules.holdLimit == 0.4)
        #expect(PagerRules.labelLinger == .seconds(1))
    }

    @Test func aDragTowardTheLeadingEdgeBringsInTheNextItem() {
        #expect(PagerRules.side(forDrag: -10) == .next)
        #expect(PagerRules.side(forDrag: 10) == .previous)
        #expect(PagerRules.side(forDrag: 0) == .previous)
    }

    @Test func neighboursStopAtTheEnds() {
        #expect(PagerRules.neighbor(of: 0, count: 3, side: .next) == 1)
        #expect(PagerRules.neighbor(of: 0, count: 3, side: .previous) == nil)
        #expect(PagerRules.neighbor(of: 2, count: 3, side: .next) == nil)
        #expect(PagerRules.neighbor(of: 2, count: 3, side: .previous) == 1)
        #expect(PagerRules.neighbor(of: 0, count: 1, side: .next) == nil)
    }

    @Test func followsTheFingerUpToAPageOrRubberBandsAtTheEnds() {
        #expect(PagerRules.offset(forDrag: -120, page: 400, hasNeighbor: true) == -120)
        #expect(PagerRules.offset(forDrag: -900, page: 400, hasNeighbor: true) == -400)
        #expect(PagerRules.offset(forDrag: 900, page: 400, hasNeighbor: true) == 400)
        #expect(PagerRules.offset(forDrag: 100, page: 400, hasNeighbor: false) == 30)
        #expect(PagerRules.offset(forDrag: -1000, page: 400, hasNeighbor: false) == -64)
    }

    @Test func movesPastHalfAPageOrOnAFlickTowardTheNeighbour() {
        #expect(PagerRules.commits(dx: -201, velocity: 0, page: 400))
        #expect(!PagerRules.commits(dx: -200, velocity: 0, page: 400))
        #expect(PagerRules.commits(dx: 210, velocity: 0, page: 400))
        #expect(PagerRules.commits(dx: -40, velocity: -800, page: 400))
        #expect(PagerRules.commits(dx: 40, velocity: 800, page: 400))
        #expect(!PagerRules.commits(dx: -40, velocity: 800, page: 400))
        #expect(!PagerRules.commits(dx: 40, velocity: -800, page: 400))
        #expect(!PagerRules.commits(dx: 0, velocity: 900, page: 400))
    }

    @Test func landsAPageOverOrBackInPlace() {
        #expect(PagerRules.landing(for: .next) == -1)
        #expect(PagerRules.landing(for: .previous) == 1)
        #expect(PagerRules.landing(for: nil) == 0)
    }

    @Test func theLabelKeepsToTheMiddleOfThePartOnScreen() {
        let label = CGRect(x: 0, y: 100, width: 120, height: 60)
        #expect(PagerRules.labelOffset(frame: label, viewport: nil, pageHeight: 600) == 0)
        #expect(PagerRules.labelOffset(frame: label, viewport: 800, pageHeight: 40) == 0)
        // Wholly on screen: the middle of the item.
        #expect(PagerRules.labelOffset(frame: label, viewport: 800, pageHeight: 600) == 270)
        // Scrolled half off the top: the middle of what's left.
        let above = CGRect(x: 0, y: -300, width: 120, height: 60)
        #expect(PagerRules.labelOffset(frame: above, viewport: 800, pageHeight: 600) == 420)
        // Running off the bottom: the middle of the part still on screen.
        let below = CGRect(x: 0, y: 700, width: 120, height: 60)
        #expect(PagerRules.labelOffset(frame: below, viewport: 800, pageHeight: 600) == 20)
        // Taller than the part on screen: never above the item.
        let low = CGRect(x: 0, y: 780, width: 120, height: 60)
        #expect(PagerRules.labelOffset(frame: low, viewport: 800, pageHeight: 600) == 0)
        // Scrolled almost out of view: held inside the item.
        let gone = CGRect(x: 0, y: -590, width: 120, height: 60)
        #expect(PagerRules.labelOffset(frame: gone, viewport: 800, pageHeight: 600) == 540)
    }
}

@Suite("Swipe-to-delete row rules")
struct SwipeRowRulesTests {
    @Test func deletesPastMostOfTheRowButNeverBeforeOneAndAHalfButtons() {
        #expect(abs(SwipeRowRules.fullThreshold(width: 400, reveal: 80) - 220) < 0.001)
        #expect(SwipeRowRules.fullThreshold(width: 100, reveal: 80) == 120)
        #expect(SwipeRowRules.isPastFull(offset: 221, width: 400, reveal: 80))
        #expect(!SwipeRowRules.isPastFull(offset: 220, width: 400, reveal: 80))
        #expect(!SwipeRowRules.isPastFull(offset: 50, width: 0, reveal: 0))
    }

    @Test func followsTheFingerAndResistsPastClosed() {
        #expect(SwipeRowRules.offset(start: 0, travel: 50, width: 400) == 50)
        #expect(SwipeRowRules.offset(start: 80, travel: 50, width: 400) == 130)
        #expect(SwipeRowRules.offset(start: 80, travel: 900, width: 400) == 400)
        #expect(SwipeRowRules.offset(start: 0, travel: -100, width: 400) == -30)
        #expect(SwipeRowRules.offset(start: 80, travel: -80, width: 400) == 0)
    }

    @Test func comesToRestClosedParkedOrDeleted() {
        #expect(SwipeRowRules.rest(offset: 30, velocity: 0, width: 400, reveal: 80) == .closed)
        #expect(SwipeRowRules.rest(offset: 41, velocity: 0, width: 400, reveal: 80) == .revealed)
        #expect(SwipeRowRules.rest(offset: 200, velocity: 0, width: 400, reveal: 80) == .revealed)
        #expect(SwipeRowRules.rest(offset: 221, velocity: 0, width: 400, reveal: 80) == .deleted)
        // A flick opens or closes; it never deletes on its own.
        #expect(SwipeRowRules.rest(offset: 20, velocity: 400, width: 400, reveal: 80) == .revealed)
        #expect(SwipeRowRules.rest(offset: 100, velocity: 4000, width: 400, reveal: 80) == .revealed)
        #expect(SwipeRowRules.rest(offset: 80, velocity: -600, width: 400, reveal: 80) == .closed)
        #expect(SwipeRowRules.rest(offset: 230, velocity: -4000, width: 400, reveal: 80) == .deleted)
    }

    @Test func restsAtItsSnapPoints() {
        #expect(SwipeRowRules.offset(at: .closed, width: 400, reveal: 80) == 0)
        #expect(SwipeRowRules.offset(at: .revealed, width: 400, reveal: 80) == 80)
        #expect(SwipeRowRules.offset(at: .deleted, width: 400, reveal: 80) == 400)
        #expect(SwipeRowRules.projection == 0.1)
    }
}

@Suite("Swipes in progress")
struct DragTests {
    @Test func aPagerSwipeBringsInTheNeighbourAndMovesToItPastHalfAPage() {
        var drag = PagerDrag()
        let began = drag.move(-100, current: 0, count: 3, page: 400)
        #expect(began)
        let beganAgain = drag.move(-250, current: 0, count: 3, page: 400)
        #expect(!beganAgain)
        #expect(drag.isDragging)
        #expect(drag.neighbor == 1)
        #expect(drag.progress == -0.625)
        let target = drag.release(velocity: 0, page: 400, cancelled: false)
        #expect(target == 1)
        #expect(!drag.isDragging)
    }

    @Test func aShortOrCancelledPagerSwipeSettlesBack() {
        var drag = PagerDrag()
        _ = drag.move(-100, current: 1, count: 3, page: 400)
        let short = drag.release(velocity: 0, page: 400, cancelled: false)
        #expect(short == nil)
        _ = drag.move(-300, current: 1, count: 3, page: 400)
        let cancelled = drag.release(velocity: -900, page: 400, cancelled: true)
        #expect(cancelled == nil)
    }

    @Test func pastTheEndThePagerRubberBandsAndStays() {
        var drag = PagerDrag()
        _ = drag.move(200, current: 0, count: 3, page: 400)
        #expect(drag.neighbor == nil)
        #expect(drag.progress == 0.15)
        let pastTheEnd = drag.release(velocity: 900, page: 400, cancelled: false)
        #expect(pastTheEnd == nil)
    }

    @Test func pagingWithoutASwipeWaitsBesideTheItemThenLands() {
        var drag = PagerDrag()
        drag.progress = 0.3
        drag.bringIn(2)
        #expect(drag.progress == 0 && drag.neighbor == 2)
        #expect(PagerDrag.landing(from: 1, to: 2) == -1)
        #expect(PagerDrag.landing(from: 1, to: 0) == 1)
        #expect(PagerDrag.landing(from: 1, to: nil) == 0)
    }

    @Test func aRowSwipeStartsWhereTheRowSitsAndRestsWhereItIsLetGo() {
        var drag = SwipeRowDrag()
        let first = drag.move(-50, from: 80, width: 400)
        #expect(first == 130)
        #expect(drag.start == 80)
        let further = drag.move(-100, from: 130, width: 400)
        #expect(further == 180)
        let rest = drag.release(at: 180, velocity: 0, width: 400, reveal: 80, cancelled: false)
        #expect(rest == .revealed)
        #expect(!drag.isDragging)
        let long = drag.move(-300, from: 0, width: 400)
        #expect(long == 300)
        let longRest = drag.release(at: 300, velocity: -100, width: 400, reveal: 80, cancelled: false)
        #expect(longRest == .deleted)
    }

    @Test func aCancelledRowSwipeGoesBackToWhereItStarted() {
        var open = SwipeRowDrag()
        _ = open.move(-10, from: 80, width: 400)
        let backOpen = open.release(at: 90, velocity: 0, width: 400, reveal: 80, cancelled: true)
        #expect(backOpen == .revealed)
        var closed = SwipeRowDrag()
        _ = closed.move(-300, from: 0, width: 400)
        let backClosed = closed.release(at: 300, velocity: 0, width: 400, reveal: 80, cancelled: true)
        #expect(backClosed == .closed)
    }

    @Test func anEdgeSwipeReportsHowFarItWentAndWhetherItWentThrough() {
        #expect(EdgeSwipeRules.phase(for: PanEvent(phase: .changed, translation: 40, velocity: 0, width: 402)) == .moved(40))
        #expect(EdgeSwipeRules.phase(for: PanEvent(phase: .ended, translation: 200, velocity: 0, width: 402)) == .ended(committed: true))
        #expect(EdgeSwipeRules.phase(for: PanEvent(phase: .ended, translation: 40, velocity: 0, width: 402)) == .ended(committed: false))
        #expect(EdgeSwipeRules.phase(for: PanEvent(phase: .cancelled, translation: 300, velocity: 900, width: 402)) == .ended(committed: false))
    }
}
