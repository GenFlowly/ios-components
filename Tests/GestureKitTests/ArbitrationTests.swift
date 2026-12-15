import CoreGraphics
import Testing
import UIKit
@testable import GestureKit

@Suite("Which gesture wins")
struct ArbitrationTests {
    @Test func theEdgeSwipeComesFirstThenThePagerThenRows() {
        #expect(Arbitration.waits(.row, for: .pager))
        #expect(Arbitration.waits(.row, for: .edgeSwipe))
        #expect(Arbitration.waits(.pager, for: .edgeSwipe))
        #expect(!Arbitration.waits(.pager, for: .row))
        #expect(!Arbitration.waits(.edgeSwipe, for: .pager))
        #expect(!Arbitration.waits(.row, for: .row))
        #expect(GestureRank.edgeSwipe < .pager && GestureRank.pager < .row)
    }

    @Test func theStripBelongsToTheEdgeSwipe() {
        #expect(Arbitration.receives(.edgeSwipe, x: 10, width: 402, isRightToLeft: false))
        #expect(Arbitration.receives(.edgeSwipe, x: 200, width: 402, isRightToLeft: false))
        #expect(!Arbitration.receives(.pager, x: 10, width: 402, isRightToLeft: false))
        #expect(!Arbitration.receives(.row, x: 24, width: 402, isRightToLeft: false))
        #expect(Arbitration.receives(.row, x: 25, width: 402, isRightToLeft: false))
        #expect(Arbitration.receives(.pager, x: 10, width: 402, isRightToLeft: true))
        #expect(!Arbitration.receives(.pager, x: 390, width: 402, isRightToLeft: true))
    }

    @Test func eachGestureBeginsOnlyOnItsOwnKindOfDrag() {
        let sideways = CGPoint(x: -500, y: 40)
        #expect(Arbitration.begins(.edgeSwipe, velocity: CGPoint(x: 500, y: 40), isRightToLeft: false, held: 2, contentClaims: true))
        #expect(!Arbitration.begins(.edgeSwipe, velocity: sideways, isRightToLeft: false, held: 0, contentClaims: false))
        #expect(Arbitration.begins(.pager, velocity: sideways, isRightToLeft: false, held: 0.1, contentClaims: false))
        #expect(Arbitration.begins(.row, velocity: sideways, isRightToLeft: true, held: 0.1, contentClaims: false))
        #expect(!Arbitration.begins(.pager, velocity: CGPoint(x: 100, y: 400), isRightToLeft: false, held: 0.1, contentClaims: false))
        #expect(!Arbitration.begins(.row, velocity: sideways, isRightToLeft: false, held: 0.5, contentClaims: false))
        #expect(!Arbitration.begins(.pager, velocity: sideways, isRightToLeft: false, held: 0.1, contentClaims: true))
    }

    @Test func aScrollViewWithNothingToScrollDownIsHorizontal() {
        #expect(Arbitration.isHorizontalScroller(contentHeight: 44, boundsHeight: 44))
        #expect(Arbitration.isHorizontalScroller(contentHeight: 44.5, boundsHeight: 44))
        #expect(!Arbitration.isHorizontalScroller(contentHeight: 900, boundsHeight: 600))
    }

    @Test func aScrollerKeepsTheDragWhileItCanStillScrollThatWay() {
        #expect(Arbitration.scrollerKeepsDrag(offsetX: 0, contentWidth: 800, boundsWidth: 300, draggingLeft: true))
        #expect(!Arbitration.scrollerKeepsDrag(offsetX: 500, contentWidth: 800, boundsWidth: 300, draggingLeft: true))
        #expect(Arbitration.scrollerKeepsDrag(offsetX: 500, contentWidth: 800, boundsWidth: 300, draggingLeft: false))
        #expect(!Arbitration.scrollerKeepsDrag(offsetX: 0, contentWidth: 800, boundsWidth: 300, draggingLeft: false))
        #expect(!Arbitration.scrollerKeepsDrag(offsetX: 0, contentWidth: 300, boundsWidth: 300, draggingLeft: true))
    }
}

@MainActor
@Suite("The arbiter")
struct ArbiterTests {
    private let arbiter = GestureArbiter()

    @Test func gestureKitPansWaitForHigherRanks() {
        let edge = EdgeSwipePan(rank: .edgeSwipe)
        let pager = GesturePan(rank: .pager)
        let row = GesturePan(rank: .row)
        #expect(arbiter.gestureRecognizer(row, shouldRequireFailureOf: pager))
        #expect(arbiter.gestureRecognizer(pager, shouldRequireFailureOf: edge))
        #expect(!arbiter.gestureRecognizer(edge, shouldRequireFailureOf: row))
        #expect(!arbiter.gestureRecognizer(UITapGestureRecognizer(), shouldRequireFailureOf: edge))
        #expect(!arbiter.gestureRecognizer(row, shouldRequireFailureOf: UITapGestureRecognizer()))
        #expect(pager.maximumNumberOfTouches == 1)
    }

    @Test func scrollViewsWaitForTheEdgeSwipe() {
        let scroller = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 600))
        scroller.contentSize = CGSize(width: 300, height: 2000)
        let edge = EdgeSwipePan(rank: .edgeSwipe)
        #expect(arbiter.gestureRecognizer(edge, shouldBeRequiredToFailBy: scroller.panGestureRecognizer))
        #expect(!arbiter.gestureRecognizer(edge, shouldBeRequiredToFailBy: GesturePan(rank: .pager)))
        #expect(!arbiter.gestureRecognizer(edge, shouldBeRequiredToFailBy: UITapGestureRecognizer()))
        #expect(!arbiter.gestureRecognizer(UITapGestureRecognizer(), shouldBeRequiredToFailBy: scroller.panGestureRecognizer))
        #expect(!arbiter.gestureRecognizer(GesturePan(rank: .pager), shouldBeRequiredToFailBy: scroller.panGestureRecognizer))
        #expect(!arbiter.gestureRecognizer(GesturePan(rank: .pager), shouldBeRequiredToFailBy: UIPanGestureRecognizer()))
    }

    @Test func aNestedHorizontalScrollViewWaitsForThePagerAndRows() {
        let strip = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 44))
        strip.contentSize = CGSize(width: 900, height: 44)
        #expect(arbiter.gestureRecognizer(GesturePan(rank: .pager), shouldBeRequiredToFailBy: strip.panGestureRecognizer))
        #expect(arbiter.gestureRecognizer(GesturePan(rank: .row), shouldBeRequiredToFailBy: strip.panGestureRecognizer))
    }

    @Test func aPanAtRestDoesNotBegin() {
        #expect(!arbiter.gestureRecognizerShouldBegin(EdgeSwipePan(rank: .edgeSwipe)))
        #expect(!arbiter.gestureRecognizerShouldBegin(GesturePan(rank: .pager)))
        #expect(arbiter.gestureRecognizerShouldBegin(UITapGestureRecognizer()))
    }

    @Test func anEdgeSwipeNeedsATouchInTheStrip() {
        #expect(!EdgeSwipePan.startsInStrip(nil, isRightToLeft: false))
        #expect(!EdgeSwipePan.startsInStrip(UITouch(), isRightToLeft: false))
        let edge = EdgeSwipePan(rank: .edgeSwipe)
        edge.touchesBegan([], with: UIEvent())
        #expect(edge.state != .began)
    }

    @Test func aTouchOutsideAWindowGoesToEveryGesture() {
        #expect(arbiter.gestureRecognizer(GesturePan(rank: .row), shouldReceive: UITouch()))
        #expect(arbiter.gestureRecognizer(EdgeSwipePan(rank: .edgeSwipe), shouldReceive: UITouch()))
        #expect(arbiter.gestureRecognizer(UITapGestureRecognizer(), shouldReceive: UITouch()))
    }

    @Test func selectedTextAndScrollableContentKeepTheDrag() {
        let page = UIView()
        let text = UITextView()
        text.text = "Selected words"
        page.addSubview(text)
        #expect(!GestureArbiter.contentClaimsDrag(from: text, draggingLeft: true))
        text.selectedRange = NSRange(location: 0, length: 8)
        #expect(GestureArbiter.contentClaimsDrag(from: text, draggingLeft: true))

        let table = UIScrollView(frame: CGRect(x: 0, y: 0, width: 300, height: 100))
        table.contentSize = CGSize(width: 900, height: 100)
        let cell = UIView()
        table.addSubview(cell)
        #expect(GestureArbiter.contentClaimsDrag(from: cell, draggingLeft: true))
        #expect(!GestureArbiter.contentClaimsDrag(from: cell, draggingLeft: false))
        table.isScrollEnabled = false
        #expect(!GestureArbiter.contentClaimsDrag(from: cell, draggingLeft: true))
        #expect(!GestureArbiter.contentClaimsDrag(from: nil, draggingLeft: true))
    }

    @Test func aPanReportsItsStateTowardTheTrailingEdge() {
        #expect(GesturePanRecognizer.event(state: .began, translation: 30, velocity: 100, width: 402, isRightToLeft: false)
            == PanEvent(phase: .changed, translation: 30, velocity: 100, width: 402))
        #expect(GesturePanRecognizer.event(state: .changed, translation: 30, velocity: 100, width: 402, isRightToLeft: true)
            == PanEvent(phase: .changed, translation: -30, velocity: -100, width: 402))
        #expect(GesturePanRecognizer.event(state: .ended, translation: -60, velocity: -500, width: 402, isRightToLeft: false)?.phase == .ended)
        #expect(GesturePanRecognizer.event(state: .cancelled, translation: 60, velocity: 500, width: 402, isRightToLeft: false)
            == PanEvent(phase: .cancelled, translation: 60, velocity: 0, width: 402))
        #expect(GesturePanRecognizer.event(state: .failed, translation: 0, velocity: 0, width: 402, isRightToLeft: false)?.phase == .cancelled)
        #expect(GesturePanRecognizer.event(state: .possible, translation: 0, velocity: 0, width: 402, isRightToLeft: false) == nil)
    }
}
