import ComponentKit
import DesignKit
import SwiftUI

struct ScreensPage: View {
    @State private var taps = 0
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        GalleryScaffold(id: "screens", title: "Empty, error and loading") {
            GallerySection("Try it") {
                ScreenFrame {
                    ErrorStateView(samples("Your entries couldn’t load"), message: samples("Check your connection.")) { taps += 1 }
                }
                ScreenFrame {
                    EmptyStateView(samples("No entries yet"), systemImage: "book", actionTitle: samples("Write today’s entry")) { taps += 1 }
                }
                Text(samples("Taps: \(taps)"))
                    .themeFont(.callout)
                    .foregroundStyle(theme.colors.textSecondary)
                    .accessibilityIdentifier("screens.count")
            }
            ScreenStates()
        }
    }
}

/// Empty with and without a button, an error with the default title and Try again, an error with its own title and
/// nothing to retry (an app that couldn't start), and loading with and without its own text.
struct ScreenStates: View {
    @Environment(\.samples) private var samples

    var body: some View {
        StateColumn {
            GallerySection("Empty, with a button") {
                ScreenFrame {
                    EmptyStateView(samples("No entries yet"), message: samples("What you learn each day shows up here."), systemImage: "book", actionTitle: samples("Write today’s entry")) {}
                }
            }
            GallerySection("Empty, just a message") {
                ScreenFrame { EmptyStateView(samples("Nothing found")) }
            }
            GallerySection("Error, with Try again") {
                ScreenFrame { ErrorStateView(message: samples("Check your connection.")) {} }
            }
            GallerySection("Error, nothing to retry") {
                ScreenFrame { ErrorStateView(samples("Your journal could not be opened"), message: samples("The database file is damaged.")) }
            }
            GallerySection("Loading") {
                ScreenFrame { LoadingStateView() }
                ScreenFrame { LoadingStateView(samples("Downloading your entries")) }
            }
        }
    }
}

/// A screen-sized state drawn as a card, so several fit on a page.
struct ScreenFrame<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.theme) private var theme

    var body: some View {
        content
            .background(theme.colors.surface, in: RoundedRectangle(cornerRadius: theme.radii.l, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: theme.radii.l, style: .continuous).strokeBorder(theme.colors.border))
    }
}
