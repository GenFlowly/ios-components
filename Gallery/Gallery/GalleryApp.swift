import DesignKit
import LocalizationKit
import SwiftUI

@main
struct GalleryApp: App {
    var body: some Scene {
        WindowGroup {
            GalleryRoot(initialTheme: LaunchOptions.current.theme, initialPage: LaunchOptions.current.page)
                .preferredColorScheme(LaunchOptions.current.appearance)
        }
    }
}

/// UI tests pick the theme with `-galleryTheme warm|brand`, the appearance with `-galleryAppearance light|dark`, and
/// a page to open at launch with `-galleryPage <id>`.
struct LaunchOptions {
    var theme: GalleryTheme = .warm
    var appearance: ColorScheme?
    var page: String?

    static var current: LaunchOptions { LaunchOptions(arguments: ProcessInfo.processInfo.arguments) }

    init(arguments: [String]) {
        if let index = arguments.firstIndex(of: "-galleryTheme"), index + 1 < arguments.count,
           let theme = GalleryTheme(rawValue: arguments[index + 1]) {
            self.theme = theme
        }
        if let index = arguments.firstIndex(of: "-galleryAppearance"), index + 1 < arguments.count {
            appearance = switch arguments[index + 1] {
            case "dark": .dark
            case "light": .light
            default: nil
            }
        }
        if let index = arguments.firstIndex(of: "-galleryPage"), index + 1 < arguments.count {
            page = arguments[index + 1]
        }
    }

    init(theme: GalleryTheme = .warm, appearance: ColorScheme? = nil) {
        self.theme = theme
        self.appearance = appearance
    }
}

/// Every part of the library, one page each (`GalleryPage.all`), under either test theme, in the language chosen on
/// the language picker page (System at each launch, so `-AppleLanguages` picks it).
struct GalleryRoot: View {
    @State var selection: GalleryTheme
    @State private var path: [String]
    @State private var language: LanguageChoice

    init(initialTheme: GalleryTheme = .warm, initialPage: String? = nil) {
        _selection = State(initialValue: initialTheme)
        _path = State(initialValue: initialPage.map { [$0] } ?? [])
        _language = State(initialValue: GalleryLanguage.freshChoice())
    }

    var body: some View {
        NavigationStack(path: $path) {
            List(GalleryPage.all) { page in
                NavigationLink(value: page.id) {
                    Text(verbatim: page.title)
                }
                .accessibilityIdentifier("gallery.page.\(page.id)")
            }
            .navigationTitle(Text(verbatim: "Gallery"))
            .navigationDestination(for: String.self) { id in GalleryPage.named(id)?.view() }
            .toolbar {
                Picker(selection: $selection) {
                    ForEach(GalleryTheme.allCases) { theme in
                        Text(verbatim: theme.rawValue.capitalized).tag(theme)
                    }
                } label: {
                    Text(verbatim: "Test theme")
                }
                .accessibilityIdentifier("gallery.theme")
            }
        }
        .theme(selection.theme)
        .environment(language)
        .environment(\.locale, language.locale)
        .environment(\.layoutDirection, language.layoutDirection)
    }
}

/// The gallery's language choice lives for one launch: each launch starts at System, so UI tests pick a language
/// with `-AppleLanguages` and never inherit one an earlier run chose.
enum GalleryLanguage {
    static let suite = "com.genflowly.components.gallery.language"

    @MainActor static func freshChoice() -> LanguageChoice {
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        return LanguageChoice(defaults: defaults, domain: suite)
    }
}
