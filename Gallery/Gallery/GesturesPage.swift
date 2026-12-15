import DesignKit
import GestureKit
import SwiftUI

/// The three gestures on one scrolling page, each in its own zone: a swipe in from the leading edge goes back, the
/// cards page sideways, and the rows swipe to delete. Text below them makes the page scroll. Every gesture also has
/// its alternatives: the Back button, the pager's buttons, context menus and VoiceOver actions.
struct GesturesPage: View {
    @Environment(\.theme) private var theme
    @Environment(\.dismiss) private var dismiss
    private let onBack: (() -> Void)?

    @State private var card = GestureSamples.cards[0].id
    @State private var rows = GestureSamples.rows
    @State private var openRow: String?
    @State private var deleted: [String] = []

    /// - Parameter onBack: Runs instead of going back, for tests that host the page on its own.
    init(onBack: (() -> Void)? = nil) {
        self.onBack = onBack
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.l) {
                heading("Pager")
                Pager(GestureSamples.cards, selection: $card, alternatives: .voiceOverAction, .buttons, .contextMenuItems) { card in
                    Text(verbatim: card.title)
                } content: { card in
                    GestureCard(card: card)
                }
                note("Showing \(GestureSamples.title(of: card))", id: "gestures.pager.current")

                heading("Rows")
                VStack(spacing: 0) {
                    ForEach(rows) { row in
                        rowView(row)
                        if row.id != rows.last?.id {
                            theme.colors.border.frame(height: 1).accessibilityHidden(true) // values: a hairline divider
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: theme.radii.m))
                .overlay(RoundedRectangle(cornerRadius: theme.radii.m).strokeBorder(theme.colors.border))
                note(deleted.isEmpty ? "Nothing deleted" : "Deleted \(deleted.joined(separator: ", "))", id: "gestures.rows.deleted")
                Button {
                    rows = GestureSamples.rows
                    deleted = []
                } label: {
                    Text(verbatim: "Put the rows back")
                        .themeFont(.callout)
                        .frame(minHeight: 44) // values: the 44 pt minimum tap target
                        .contentShape(.rect)
                }
                .foregroundStyle(theme.colors.primary)
                .accessibilityIdentifier("gestures.rows.reset")

                heading("Reading")
                ForEach(GestureSamples.paragraphs, id: \.self) { paragraph in
                    Text(verbatim: paragraph)
                        .themeFont(.body)
                        .foregroundStyle(theme.colors.textPrimary)
                        .accessibilityIdentifier("gestures.reading")
                }
                Text(verbatim: "End of the page")
                    .themeFont(.caption)
                    .foregroundStyle(theme.colors.textSecondary)
                    .accessibilityIdentifier("gestures.end")
            }
            .padding(theme.spacing.l)
        }
        .background(theme.colors.background)
        .navigationTitle(Text(verbatim: "Gestures"))
        .navigationBarBackButtonHidden()
        .edgeSwipe(.back, alternatives: .voiceOverAction, .button) {
            if let onBack { onBack() } else { dismiss() }
        }
    }

    @ViewBuilder
    private func rowView(_ row: GestureSamples.Row) -> some View {
        let delete = {
            withAnimation { rows.removeAll { $0.id == row.id } }
            deleted.append(row.title)
        }
        if row.hasButton {
            SwipeToDeleteRow(id: row.id, openRow: $openRow, alternatives: .button, .voiceOverAction, onDelete: delete) {
                rowLabel(row)
            }
            .accessibilityIdentifier("gestures.row.\(row.id)")
        } else {
            SwipeToDeleteRow(id: row.id, openRow: $openRow, alternatives: .voiceOverAction, .contextMenuItem, onDelete: delete) {
                rowLabel(row)
            }
            .accessibilityIdentifier("gestures.row.\(row.id)")
        }
    }

    private func rowLabel(_ row: GestureSamples.Row) -> some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            Text(verbatim: row.title).themeFont(.body).foregroundStyle(theme.colors.textPrimary).accessibilityIdentifier("gestures.text")
            Text(verbatim: row.detail).themeFont(.caption).foregroundStyle(theme.colors.textSecondary).accessibilityIdentifier("gestures.text")
        }
    }

    private func heading(_ title: String) -> some View {
        Text(verbatim: title)
            .themeFont(.headline)
            .foregroundStyle(theme.colors.textPrimary)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("gallery.section")
    }

    private func note(_ text: String, id: String) -> some View {
        Text(verbatim: text)
            .themeFont(.caption)
            .foregroundStyle(theme.colors.textSecondary)
            .accessibilityIdentifier(id)
    }
}

/// One card in the pager: a title over a few lines, of different lengths so the pager's height follows the card on
/// show.
struct GestureCard: View {
    @Environment(\.theme) private var theme
    let card: GestureSamples.Card

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.s) {
            Text(verbatim: card.title).themeFont(.title).foregroundStyle(theme.colors.textPrimary).accessibilityIdentifier("gestures.text")
            Text(verbatim: card.body).themeFont(.body).foregroundStyle(theme.colors.textSecondary).accessibilityIdentifier("gestures.text")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(theme.spacing.l)
        .background(theme.colors.surface, in: RoundedRectangle(cornerRadius: theme.radii.l))
        .overlay(RoundedRectangle(cornerRadius: theme.radii.l).strokeBorder(theme.colors.border))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("gestures.card.\(card.id)")
    }
}

/// The gallery's sample cards, rows and text.
enum GestureSamples {
    struct Card: Identifiable, Hashable {
        let id: String
        let title: String
        let body: String
    }

    struct Row: Identifiable, Hashable {
        let id: String
        let title: String
        let detail: String
        /// Shows a Delete button instead of offering Delete in its context menu.
        var hasButton = false
    }

    static let cards = [
        Card(id: "first", title: "First", body: "Swipe toward the leading edge for the next card."),
        Card(id: "second", title: "Second", body: "The pager takes its height from the card on show, so this one is taller: it has a second sentence, and a third to make sure."),
        Card(id: "third", title: "Third", body: "The last card. Swiping on pulls back like a rubber band."),
    ]

    static let rows = [
        Row(id: "milk", title: "Milk", detail: "A short swipe shows Delete"),
        Row(id: "bread", title: "Bread", detail: "A long swipe deletes"),
        Row(id: "eggs", title: "Eggs", detail: "Touch and hold for the menu"),
        Row(id: "tea", title: "Tea", detail: "Delete has its own button", hasButton: true),
    ]

    static let paragraphs = [
        "Scroll up and down anywhere on this page, over the cards and the rows too: vertical drags stay with the scroll view.",
        "A swipe that starts in the narrow strip along the leading edge goes back, even over a card or a row. Start it a little further in and the card or row takes it instead.",
        "Each gesture has another way to do the same: the Back button, the pager's arrows, the rows' context menu and Delete button, and VoiceOver actions.",
        "A swipe that heads more up or down than sideways is a scroll, wherever it starts. The pager and the rows only take drags that are clearly sideways.",
        "Touch and hold a card or a row, and its menu opens instead of a swipe starting.",
        "The edge strip is 24 points wide, as wide as the system's own back swipe. Pagers and rows leave touches that start there alone.",
        "A swipe goes through when it's carried far enough, or flicked fast enough the way it was heading. Otherwise it settles back.",
        "Rows give way to the pager, and the pager gives way to the edge swipe. A horizontal scroll view inside the pager waits for it.",
        "With Reduce Motion on, pages and rows change without sliding.",
        "This text is here so the page is taller than the screen.",
    ]

    static func title(of card: Card.ID) -> String {
        cards.first { $0.id == card }?.title ?? card
    }
}
