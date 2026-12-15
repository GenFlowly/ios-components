import DesignKit
@testable import GestureKit
import Observation
import SwiftUI
import Testing
import UIKit

/// The views in a window, as VoiceOver reaches them: each gesture's alternative does the gesture's job.
@MainActor
@Suite("Gestures without the gesture", .serialized)
struct HostedTests {
    @Observable
    final class Model {
        var selection = 0
        var openRow: Int?
        var deleted = 0
        var menus = 0
    }

    private struct Card: Identifiable {
        let id: Int
        let title: String
    }

    private static let cards = [Card(id: 0, title: "First card"), Card(id: 1, title: "Second card"), Card(id: 2, title: "Third card")]

    private struct Screen: View {
        @Bindable var model: Model

        var body: some View {
            NavigationStack {
                VStack {
                    Pager(HostedTests.cards, selection: $model.selection, alternatives: .voiceOverAction, .buttons, .contextMenuItems) {
                        Text($0.title)
                    } content: { card in
                        Text(card.title)
                    }
                    SwipeToDeleteRow(id: 1, openRow: $model.openRow, alternatives: .voiceOverAction, .contextMenuItem, onDelete: { model.deleted += 1 }) {
                        Text("Milk")
                    }
                    Text("Footer")
                }
                .edgeSwipe(.openMenu, alternatives: .voiceOverAction, .button) { model.menus += 1 }
            }
        }
    }

    /// Turns on the accessibility runtime in this process, as VoiceOver or a UI test does, so SwiftUI builds its
    /// accessibility elements. KIF turns it on the same way.
    private static let accessibilityRuntime: Bool = {
        guard let library = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW),
              let symbol = dlsym(library, "_AXSSetAutomationEnabled") else { return false }
        typealias SetEnabled = @convention(c) (Int32) -> Void
        unsafeBitCast(symbol, to: SetEnabled.self)(1)
        return true
    }()

    private func host(_ model: Model) throws -> UIWindow {
        try #require(Self.accessibilityRuntime)
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 402, height: 874))
        window.rootViewController = UIHostingController(rootView: Screen(model: model).theme(.missing))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return window
    }

    private func elements(under root: NSObject) -> [NSObject] {
        var found: [NSObject] = []
        var seen = Set<ObjectIdentifier>()
        func visit(_ node: NSObject, depth: Int) {
            guard depth < 80, seen.insert(ObjectIdentifier(node)).inserted else { return }
            if node.isAccessibilityElement { found.append(node) }
            if let children = node.accessibilityElements as? [NSObject] {
                children.forEach { visit($0, depth: depth + 1) }
            }
            if let view = node as? UIView {
                view.subviews.forEach { visit($0, depth: depth + 1) }
            }
        }
        visit(root, depth: 0)
        return found
    }

    /// The custom action `name` on the element labelled `label`, once it shows.
    private func action(_ name: String, on label: String, in window: UIWindow) async -> UIAccessibilityCustomAction? {
        for _ in 0..<50 {
            window.layoutIfNeeded()
            let element = elements(under: window).first { $0.accessibilityLabel == label }
            if let found = element?.accessibilityCustomActions?.first(where: { $0.name == name }) { return found }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return nil
    }

    private func perform(_ action: UIAccessibilityCustomAction) {
        if let handler = action.actionHandler {
            _ = handler(action)
        } else if let target = action.target as? NSObject {
            _ = target.perform(action.selector, with: action)
        }
    }

    private func waitUntil(_ condition: () -> Bool) async -> Bool {
        for _ in 0..<50 where !condition() {
            try? await Task.sleep(for: .milliseconds(100))
        }
        return condition()
    }

    @Test func thePagerPagesFromVoiceOverActions() async throws {
        let model = Model()
        let window = try host(model)
        perform(try #require(await action("Next", on: "First card", in: window)))
        #expect(await waitUntil { model.selection == 1 })
        perform(try #require(await action("Previous", on: "Second card", in: window)))
        #expect(await waitUntil { model.selection == 0 })
        try await Task.sleep(for: .milliseconds(1200))
        window.isHidden = true
    }

    @Test func theRowDeletesFromVoiceOverAndOpensFromItsBinding() async throws {
        let model = Model()
        let window = try host(model)
        perform(try #require(await action("Delete", on: "Milk", in: window)))
        #expect(model.deleted == 1)
        model.openRow = 1
        try await Task.sleep(for: .milliseconds(600))
        model.openRow = 2
        try await Task.sleep(for: .milliseconds(600))
        #expect(model.openRow == 2, "a row closing leaves another row's opening alone")
        window.isHidden = true
    }

    @Test func theEdgeSwipeOpensTheMenuFromVoiceOver() async throws {
        let model = Model()
        let window = try host(model)
        perform(try #require(await action("Menu", on: "Footer", in: window)))
        #expect(model.menus == 1)
        window.isHidden = true
    }
}
