import DesignKit
import SwiftUI

@main
struct GalleryApp: App {
    var body: some Scene {
        WindowGroup {
            GalleryRoot(initialTheme: LaunchOptions.current.theme)
                .preferredColorScheme(LaunchOptions.current.appearance)
        }
    }
}

/// UI tests pick the theme with `-galleryTheme warm|brand` and the appearance with `-galleryAppearance light|dark`.
struct LaunchOptions {
    var theme: GalleryTheme = .warm
    var appearance: ColorScheme?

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
    }

    init(theme: GalleryTheme = .warm, appearance: ColorScheme? = nil) {
        self.theme = theme
        self.appearance = appearance
    }
}

/// Every part of the library, one page each, under either test theme. Pages are added as components land.
struct GalleryRoot: View {
    @State var selection: GalleryTheme

    init(initialTheme: GalleryTheme = .warm) {
        _selection = State(initialValue: initialTheme)
    }

    var body: some View {
        NavigationStack {
            List {
                NavigationLink(value: "theme") {
                    Text(verbatim: "Theme")
                }
                .accessibilityIdentifier("gallery.page.theme")
                NavigationLink {
                    GesturesPage()
                } label: {
                    Text(verbatim: "Gestures")
                }
                .accessibilityIdentifier("gallery.page.gestures")
            }
            .navigationTitle(Text(verbatim: "Gallery"))
            .navigationDestination(for: String.self) { _ in ThemePage() }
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
    }
}
