import SwiftUI

/// GestureKit's own text, from its String Catalog.
enum Strings {
    static var back: Text {
        Text("gesture.back", bundle: .module, comment: "Name of the action a swipe in from the screen's leading edge performs: going back to the previous screen. Label of an icon-only toolbar button (read by VoiceOver) and of a VoiceOver action. One or two words, under 15 characters.")
    }

    static var menu: Text {
        Text("gesture.menu", bundle: .module, comment: "Name of the action a swipe in from the screen's leading edge performs: opening the app's menu. Label of an icon-only toolbar button (read by VoiceOver) and of a VoiceOver action. One word, under 15 characters.")
    }

    static var delete: Text {
        Text("gesture.delete", bundle: .module, comment: "Button uncovered by swiping a list row toward the leading edge; it deletes the row. Also a context menu item and a VoiceOver action on the row. Shown under a trash icon in a narrow button: one word, under 12 characters.")
    }

    static var next: Text {
        Text("gesture.next", bundle: .module, comment: "Button, context menu item and VoiceOver action that show the next item in a pager (items shown one at a time, swiped sideways). The button shows only an arrow; VoiceOver reads this. One word, under 15 characters.")
    }

    static var previous: Text {
        Text("gesture.previous", bundle: .module, comment: "Button, context menu item and VoiceOver action that show the previous item in a pager (items shown one at a time, swiped sideways). The button shows only an arrow; VoiceOver reads this. One word, under 15 characters.")
    }

    static func position(_ position: Int, of count: Int) -> Text {
        Text("gesture.position \(position) \(count)", bundle: .module, comment: "Caption between a pager's Previous and Next buttons, and what VoiceOver says after paging: which item is on show. %1$lld is the item's number, counting from 1; %2$lld is how many items there are. Under 20 characters.")
    }

    static func positionText(_ position: Int, of count: Int) -> String {
        String(localized: "gesture.position \(position) \(count)", bundle: .module, comment: "Caption between a pager's Previous and Next buttons, and what VoiceOver says after paging: which item is on show. %1$lld is the item's number, counting from 1; %2$lld is how many items there are. Under 20 characters.")
    }
}
