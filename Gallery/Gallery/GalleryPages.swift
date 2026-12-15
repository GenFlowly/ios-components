import DesignKit
import SwiftUI

/// One page of the gallery. Its link in the list is `gallery.page.<id>`; the page itself is `gallery.<id>Page`.
struct GalleryPage: Identifiable {
    let id: String
    let title: String
    let view: @MainActor () -> AnyView

    init<Page: View>(_ id: String, _ title: String, _ view: @escaping @MainActor () -> Page) {
        self.id = id
        self.title = title
        self.view = { AnyView(view()) }
    }

    /// Every page, in list order. A new page is one line here.
    @MainActor static let all: [GalleryPage] = [
        GalleryPage("theme", "Theme") { ThemePage() },
        GalleryPage("rows", "Rows") { RowsPage() },
        GalleryPage("buttons", "Buttons") { ButtonsPage() },
        GalleryPage("iconButtons", "Icon buttons") { IconButtonsPage() },
        GalleryPage("toast", "Toast") { ToastPage() },
        GalleryPage("deleteConfirmation", "Delete confirmation") { DeleteConfirmationPage() },
        GalleryPage("flow", "Flow layout") { FlowPage() },
        GalleryPage("progress", "Progress") { ProgressPage() },
        GalleryPage("statusPill", "Status pill") { StatusPillPage() },
        GalleryPage("screens", "Empty, error and loading") { ScreensPage() },
        GalleryPage("language", "Language picker") { LanguagePage() },
        GalleryPage("numbers", "Plurals and numbers") { NumbersPage() },
        GalleryPage("gestures", "Gestures") { GesturesPage() },
    ]

    @MainActor static func named(_ id: String) -> GalleryPage? {
        all.first { $0.id == id }
    }
}

/// A page of states: a column of sections on the theme's background, scrolling.
struct GalleryScaffold<Content: View>: View {
    let id: String
    let title: String
    @ViewBuilder let content: Content
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.xl) {
                content
            }
            .padding(theme.spacing.l)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(theme.colors.background)
        .navigationTitle(Text(verbatim: title))
        .accessibilityIdentifier("gallery.\(id)Page")
    }
}

/// One state, or a few, under a small heading naming it.
struct GallerySection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    @Environment(\.theme) private var theme

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.s) {
            Text(verbatim: title)
                .themeFont(.caption)
                .foregroundStyle(theme.colors.textSecondary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("gallery.section")
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A state column: sections spaced as on a page, for a page and its screenshot comparison alike.
struct StateColumn<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.xl) {
            content
        }
    }
}

/// Demo text from the gallery's String Catalog, in the gallery's language (`\.locale`), so every component shows
/// real text in each of the nine languages: tall scripts (Hindi, Bengali), right to left (Arabic), long words.
struct Samples {
    let locale: Locale

    func callAsFunction(_ key: String.LocalizationValue) -> String {
        var resource = LocalizedStringResource(key)
        resource.locale = locale
        return String(localized: resource)
    }
}

extension EnvironmentValues {
    var samples: Samples { Samples(locale: locale) }
}

extension View {
    /// What the gallery's root gives every page: a test theme and a language choice. For rendering a page alone.
    func galleryEnvironment(_ theme: GalleryTheme) -> some View {
        self.theme(theme.theme).environment(GalleryLanguage.freshChoice())
    }
}
