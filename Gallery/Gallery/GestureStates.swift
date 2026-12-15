import DesignKit
@_spi(Snapshots) import GestureKit
import SwiftUI

/// The pager in each state it can be seen in: at rest with its buttons, part-way to the next card with the labels
/// showing, and pulled past the first card against the rubber band.
struct PagerStates: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.xl) {
            pager(at: 0)
            pager(at: 0).posed(progress: -0.35)
            pager(at: 0).posed(progress: 0.1)
        }
    }

    private func pager(at index: Int) -> Pager<GestureSamples.Card, GestureCard> {
        Pager(GestureSamples.cards, selection: .constant(GestureSamples.cards[index].id), alternatives: .buttons) { card in
            Text(verbatim: card.title)
        } content: { card in
            GestureCard(card: card)
        }
    }
}

/// The swipe-to-delete row in each state it can be seen in: closed, parked on Delete, carried past the point where
/// letting go deletes, and with its own Delete button.
struct SwipeRowStates: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.l) {
            row(GestureSamples.rows[0], open: nil, alternatives: .voiceOverAction)
            row(GestureSamples.rows[1], open: GestureSamples.rows[1].id, alternatives: .voiceOverAction)
            row(GestureSamples.rows[2], open: nil, alternatives: .voiceOverAction).posed(share: 0.7)
            row(GestureSamples.rows[3], open: nil, alternatives: .button)
        }
    }

    private func row(_ row: GestureSamples.Row, open: String?, alternatives: SwipeToDeleteAlternative) -> SwipeToDeleteRow<String, some View, EmptyView> {
        SwipeToDeleteRow(id: row.id, openRow: .constant(open), alternatives: alternatives, onDelete: {}) {
            VStack(alignment: .leading, spacing: theme.spacing.xs) {
                Text(verbatim: row.title).themeFont(.body).foregroundStyle(theme.colors.textPrimary)
                Text(verbatim: row.detail).themeFont(.caption).foregroundStyle(theme.colors.textSecondary)
            }
        }
    }
}

/// A list whose edge swipe opens a menu, to check that VoiceOver offers the menu on the list's rows.
struct MenuSwipeExample: View {
    @Environment(\.theme) private var theme
    let onOpen: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.m) {
            ForEach(GestureSamples.rows) { row in
                Text(verbatim: row.title).themeFont(.body).foregroundStyle(theme.colors.textPrimary)
            }
        }
        .edgeSwipe(.openMenu, alternatives: .voiceOverAction, perform: onOpen)
    }
}
