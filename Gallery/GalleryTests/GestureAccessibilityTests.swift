import DesignKit
import SwiftUI
import Testing
import UIKit
@testable import Gallery

/// The gesture page as VoiceOver sees it: each gesture's action is offered without the gesture.
@MainActor
@Suite("Gesture alternatives for VoiceOver", .serialized)
struct GestureAccessibilityTests {
    private final class Flag {
        var isSet = false
    }

    /// Turns on the accessibility runtime in this process, as VoiceOver or a UI test does, so SwiftUI builds its
    /// accessibility elements for a hosted view. KIF turns it on the same way.
    private static let accessibilityRuntime: Bool = {
        guard let library = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW),
              let symbol = dlsym(library, "_AXSSetAutomationEnabled") else { return false }
        typealias SetEnabled = @convention(c) (Int32) -> Void
        unsafeBitCast(symbol, to: SetEnabled.self)(1)
        return true
    }()

    private func host(_ view: some View) throws -> UIWindow {
        try #require(Self.accessibilityRuntime, "the accessibility runtime is on")
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: view.theme(.warm))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return window
    }

    /// Every accessibility element under `root`, as VoiceOver would walk them.
    private func elements(under root: NSObject) -> [NSObject] {
        var found: [NSObject] = []
        var seen = Set<ObjectIdentifier>()
        func visit(_ node: NSObject, depth: Int) {
            guard depth < 80, seen.insert(ObjectIdentifier(node)).inserted else { return }
            if node.isAccessibilityElement { found.append(node) }
            if let children = node.accessibilityElements as? [NSObject] {
                children.forEach { visit($0, depth: depth + 1) }
            } else {
                let count = node.accessibilityElementCount()
                if count != NSNotFound, count > 0 {
                    for index in 0..<count {
                        if let child = node.accessibilityElement(at: index) as? NSObject { visit(child, depth: depth + 1) }
                    }
                }
            }
            if let view = node as? UIView {
                view.subviews.forEach { visit($0, depth: depth + 1) }
            }
        }
        visit(root, depth: 0)
        return found
    }

    private func element(_ label: String, in window: UIWindow) -> NSObject? {
        elements(under: window).first { ($0.accessibilityLabel ?? "").contains(label) }
    }

    private func perform(_ action: UIAccessibilityCustomAction) {
        if let handler = action.actionHandler {
            _ = handler(action)
        } else if let target = action.target as? NSObject {
            _ = target.perform(action.selector, with: action)
        }
    }

    /// The elements found, for a failure message.
    private func summary(of window: UIWindow) -> String {
        let found = elements(under: window)
        return "\(found.count) elements: " + found.prefix(40).map { "\(type(of: $0)) \($0.accessibilityLabel ?? "-")" }.joined(separator: "; ")
    }

    /// Waits for a label to show, giving animations and state updates time to land.
    private func waitFor(_ label: String, in window: UIWindow) async -> Bool {
        for _ in 0..<40 {
            window.layoutIfNeeded()
            if element(label, in: window) != nil { return true }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return false
    }

    @Test func aRowOffersDeleteAsAVoiceOverAction() async throws {
        let window = try host(NavigationStack { GesturesPage() })
        _ = await waitFor("Milk", in: window)
        let milk = try #require(element("Milk", in: window), "the Milk row is one element; found \(summary(of: window))")
        let delete = try #require(milk.accessibilityCustomActions?.first { $0.name == "Delete" }, "Milk offers Delete")
        perform(delete)
        #expect(await waitFor("Deleted Milk", in: window))
    }

    @Test func thePagerOffersNextAndPreviousAsVoiceOverActions() async throws {
        let window = try host(NavigationStack { GesturesPage() })
        _ = await waitFor("Swipe toward the leading edge", in: window)
        let first = try #require(element("Swipe toward the leading edge", in: window), "the first card is one element; found \(summary(of: window))")
        let names = first.accessibilityCustomActions?.map(\.name) ?? []
        #expect(names.contains("Next"))
        #expect(!names.contains("Previous"), "there's nothing before the first card")
        perform(try #require(first.accessibilityCustomActions?.first { $0.name == "Next" }))
        #expect(await waitFor("Showing Second", in: window))
        let second = try #require(element("The pager takes its height", in: window))
        let then = second.accessibilityCustomActions?.map(\.name) ?? []
        #expect(then.contains("Next") && then.contains("Previous"))
    }

    @Test func anEdgeSwipeThatOpensAMenuOffersItOnTheRows() async throws {
        let opened = Flag()
        let window = try host(MenuSwipeExample { opened.isSet = true })
        _ = await waitFor("Bread", in: window)
        let bread = try #require(element("Bread", in: window), "found \(summary(of: window))")
        let menu = try #require(bread.accessibilityCustomActions?.first { $0.name == "Menu" }, "Bread offers Menu; it offers \(bread.accessibilityCustomActions?.map(\.name) ?? [])")
        perform(menu)
        #expect(opened.isSet)
    }
}
