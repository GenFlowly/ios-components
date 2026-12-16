import DesignKit
@_spi(Snapshots) @testable import GestureKit
import SwiftUI
import Testing

private struct Card: Identifiable {
    let id: Int
    let title: String
}

private let cards = [Card(id: 0, title: "First"), Card(id: 1, title: "Second"), Card(id: 2, title: "Third")]

@MainActor
private func render(_ view: some View, rightToLeft: Bool = false) -> UIImage? {
    let renderer = ImageRenderer(content: view
        .frame(width: 390)
        .environment(\.layoutDirection, rightToLeft ? .rightToLeft : .leftToRight)
        .theme(.missing))
    return renderer.uiImage
}

@MainActor
@Suite("Views draw in every state")
struct ViewTests {
    @Test func pagerDrawsAtRestMidSwipeAndAlone() {
        let selection = Binding.constant(1)
        let pager = Pager(cards, selection: selection, alternatives: .buttons, .voiceOverAction, .contextMenuItems) {
            Text($0.title)
        } content: { card in
            Text(card.title)
        }
        #expect(render(pager) != nil)
        #expect(render(pager.posed(progress: -0.4)) != nil)
        #expect(render(pager.posed(progress: 0.4), rightToLeft: true) != nil)
        let alone = Pager([cards[0]], selection: .constant(0), alternatives: .voiceOverAction) { Text($0.title) } content: { Text($0.title) }
        #expect(render(alone.posed(progress: 0.1)) != nil)
        let empty = Pager([Card](), selection: .constant(0), alternatives: .voiceOverAction) { Text($0.title) } content: { Text($0.title) }
        #expect(render(VStack { empty; Text("After") }) != nil)
    }

    @Test func rowDrawsClosedOpenAndMidSwipe() {
        let closed = SwipeToDeleteRow(id: 1, openRow: .constant(nil), alternatives: .voiceOverAction, onDelete: {}) { Text("Milk") }
        let open = SwipeToDeleteRow(id: 1, openRow: .constant(1), alternatives: .contextMenuItem, .button, onDelete: {}) {
            Text("Milk")
        }
        let withMenu = SwipeToDeleteRow(id: 1, openRow: .constant(nil), alternatives: .contextMenuItem, onDelete: {}) {
            Button("Copy") {}
        } content: {
            Text("Milk")
        }
        #expect(render(closed) != nil)
        #expect(render(open) != nil)
        #expect(render(withMenu) != nil)
        #expect(render(closed.posed(share: 0.3)) != nil)
        #expect(render(closed.posed(share: 0.8), rightToLeft: true) != nil)
    }

    @Test func edgeSwipeDrawsWithEachAlternative() {
        for action in [EdgeSwipeAction.back, .openMenu, .custom(Text("Close"), systemImage: "xmark")] {
            #expect(render(Text("Page").edgeSwipe(action, alternatives: .voiceOverAction, .button) {}) != nil)
            #expect(render(Text("Page").edgeSwipe(action, alternatives: .button, isEnabled: false, onPhase: { _ in }) {}) != nil)
        }
    }

    @Test func theRowLayoutPlacesTheButtonByThePoint() {
        #expect(SwipeRowLayout.offset(for: .closed, width: 400, reveal: 80) == 0)
        #expect(SwipeRowLayout.offset(for: .revealed, width: 400, reveal: 80) == 80)
        #expect(SwipeRowLayout.offset(for: .dragged(120), width: 400, reveal: 80) == 120)
        #expect(SwipeRowLayout.offset(for: .share(0.5), width: 400, reveal: 80) == 200)
        #expect(SwipeRowLayout.offset(for: .deleted, width: 400, reveal: 80) == 400)
    }

    @Test func thePagerHeightMovesInStepWithTheSwipe() {
        #expect(PagerLayout.height(current: 100, neighbor: nil, progress: 0.2) == 100)
        #expect(PagerLayout.height(current: 100, neighbor: 200, progress: 0) == 100)
        #expect(PagerLayout.height(current: 100, neighbor: 200, progress: -0.25) == 125)
        #expect(PagerLayout.height(current: 200, neighbor: 100, progress: 0.25) == 175)
        #expect(PagerLayout.height(current: 100, neighbor: 200, progress: -1) == 200)
        #expect(PagerLayout.height(current: 100, neighbor: 200, progress: 1.5) == 200)
        let layout = PagerLayout(progress: -0.5, neighborSide: .next, gap: 20) {
            Color.clear.frame(height: 100)
            Color.clear.frame(height: 200)
        }
        let size = UIHostingController(rootView: layout).sizeThatFits(in: CGSize(width: 390, height: CGFloat.greatestFiniteMagnitude))
        #expect(size.height == 150)
    }

    @Test func thePagerCutsItemsOffAtItsBottomOnlyWhileTwoShow() {
        let bounds = CGRect(x: 0, y: 0, width: 100, height: 50)
        #expect(PagerWindow(gap: 20, isCutting: true).path(in: bounds).boundingRect == CGRect(x: -120, y: -120, width: 340, height: 170))
        #expect(PagerWindow(gap: 20, isCutting: false).path(in: bounds).boundingRect == CGRect(x: -120, y: -120, width: 340, height: 290))
    }

    @Test func actionsNameThemselves() {
        #expect(EdgeSwipeAction.back.isBack)
        #expect(EdgeSwipeAction.back.systemImage == "chevron.backward")
        #expect(!EdgeSwipeAction.openMenu.isBack)
        #expect(EdgeSwipeAction.custom(Text("Close"), systemImage: "xmark").systemImage == "xmark")
        #expect(EdgeSwipePhase.moved(3) != .ended(committed: true))
        #expect(PanEvent(phase: .ended, translation: 1, velocity: 2, width: 3).phase == .ended)
    }
}
