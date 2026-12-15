import SwiftUI

/// What an edge swipe does, named for its alternatives: the toolbar button's label and icon, and the VoiceOver
/// action.
public struct EdgeSwipeAction {
    let title: Text
    let systemImage: String
    let isBack: Bool

    /// Goes back to the previous screen.
    public static var back: EdgeSwipeAction {
        EdgeSwipeAction(title: Strings.back, systemImage: "chevron.backward", isBack: true)
    }

    /// Opens the app's menu.
    public static var openMenu: EdgeSwipeAction {
        EdgeSwipeAction(title: Strings.menu, systemImage: "line.3.horizontal", isBack: false)
    }

    /// Anything else, named by the app.
    public static func custom(_ title: Text, systemImage: String) -> EdgeSwipeAction {
        EdgeSwipeAction(title: title, systemImage: systemImage, isBack: false)
    }
}

/// Where an edge swipe has got to, for a view that follows the finger (a menu sliding in).
public enum EdgeSwipePhase: Sendable, Equatable {
    /// The finger is down and has travelled this many points from the edge.
    case moved(CGFloat)
    /// The finger lifted, or the swipe was cancelled; it went through or it didn't.
    case ended(committed: Bool)
}

public extension View {
    /// Runs `perform` when a swipe that starts in the strip along the leading edge (`EdgeSwipeRules.strip`) goes
    /// through: carried past 30% of the width, or flicked. Scroll views, pagers and rows under the strip wait for it;
    /// everywhere else they get the touch first. It goes on the screen's root view, and does nothing while
    /// `isEnabled` is false (a dialog is up, a menu is already open). A SwiftUI `DragGesture` inside the view wins
    /// over it, so content must never add one without checking `EdgeSwipeRules.startsInStrip` first.
    ///
    /// - Parameters:
    ///   - action: What the swipe does, named for its alternatives.
    ///   - alternatives: At least one other way to do it, put in place here.
    ///   - onPhase: Follows the finger, for a view that slides in with it.
    func edgeSwipe(
        _ action: EdgeSwipeAction,
        alternatives first: EdgeSwipeAlternative,
        _ more: EdgeSwipeAlternative...,
        isEnabled: Bool = true,
        onPhase: ((EdgeSwipePhase) -> Void)? = nil,
        perform: @escaping () -> Void
    ) -> some View {
        modifier(EdgeSwipe(
            action: action,
            alternatives: Set([first] + more),
            isEnabled: isEnabled,
            onPhase: onPhase,
            perform: perform
        ))
    }
}

private struct EdgeSwipe: ViewModifier {
    let action: EdgeSwipeAction
    let alternatives: Set<EdgeSwipeAlternative>
    let isEnabled: Bool
    let onPhase: ((EdgeSwipePhase) -> Void)?
    let perform: () -> Void
    @Environment(\.layoutDirection) private var layoutDirection
    @State private var commits = 0

    func body(content: Content) -> some View {
        content
            .contentShape(.rect)
            .gesture(GesturePanRecognizer(rank: .edgeSwipe, isEnabled: isEnabled, isRightToLeft: layoutDirection == .rightToLeft, onEvent: handle))
            .sensoryFeedback(.impact, trigger: commits)
            .modifier(VoiceOverAlternative(action: action, isOn: alternatives.contains(.voiceOverAction) && isEnabled, perform: perform))
            .toolbar {
                if alternatives.contains(.button) {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: perform) {
                            Label {
                                action.title
                            } icon: {
                                Image(systemName: action.systemImage)
                            }
                        }
                        .disabled(!isEnabled)
                    }
                }
            }
    }

    private func handle(_ event: PanEvent) {
        let phase = EdgeSwipeRules.phase(for: event)
        onPhase?(phase)
        if phase == .ended(committed: true) {
            commits += 1
            perform()
        }
    }
}

private struct VoiceOverAlternative: ViewModifier {
    let action: EdgeSwipeAction
    let isOn: Bool
    let perform: () -> Void

    func body(content: Content) -> some View {
        if !isOn {
            content
        } else if action.isBack {
            content.accessibilityAction(.escape, perform)
        } else {
            content.accessibilityAction(named: action.title, perform)
        }
    }
}
