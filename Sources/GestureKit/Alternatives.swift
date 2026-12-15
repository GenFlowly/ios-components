/// Another way to do what an edge swipe does, for people who don't swipe: VoiceOver, Switch Control, Voice Control
/// or a pointer. `edgeSwipe` takes at least one, and puts it in place itself.
public enum EdgeSwipeAlternative: Hashable, Sendable {
    /// For Back, VoiceOver's own back gesture, the two-finger scrub. For anything else, a VoiceOver action named
    /// after it, offered on each element of the view that has no actions of its own.
    case voiceOverAction
    /// A button at the leading end of the navigation bar. Hide the system back button when the swipe goes back.
    case button
}

/// Another way to page than swiping. A `Pager` takes at least one, and puts it in place itself.
public enum PagerAlternative: Hashable, Sendable {
    /// Next and Previous as VoiceOver actions on the item on show.
    case voiceOverAction
    /// Previous and Next buttons under the pager, with the position between them.
    case buttons
    /// Next and Previous in the pager's context menu (touch and hold).
    case contextMenuItems
}

/// Another way to delete a row than swiping it. A `SwipeToDeleteRow` takes at least one, and puts it in place
/// itself.
public enum SwipeToDeleteAlternative: Hashable, Sendable {
    /// Delete as a VoiceOver action on the row.
    case voiceOverAction
    /// A Delete button with a trash icon at the row's trailing end.
    case button
    /// Delete in the row's context menu (touch and hold).
    case contextMenuItem
}
