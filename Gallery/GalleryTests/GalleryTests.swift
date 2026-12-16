import DesignKit
import SwiftUI
import TestKit
import Testing
import UIKit
@testable import Gallery

@Suite("Gallery test themes")
struct GalleryThemeTests {
    @Test(arguments: GalleryTheme.allCases)
    func eachTestThemePassesTheThemeCheck(_ theme: GalleryTheme) {
        let problems = ThemeChecks.problems(for: theme.theme)
        #expect(problems.isEmpty, "\(theme.rawValue): \(problems.joined(separator: "\n"))")
    }

    @Test func launchArgumentsPickTheTheme() {
        #expect(LaunchOptions(arguments: ["Gallery", "-galleryTheme", "brand"]).theme == .brand)
        #expect(LaunchOptions(arguments: ["Gallery", "-galleryTheme", "nope"]).theme == .warm)
        #expect(LaunchOptions(arguments: ["Gallery", "-galleryTheme"]).theme == .warm)
        #expect(LaunchOptions(arguments: []).theme == .warm)
        #expect(LaunchOptions(theme: .brand).theme == .brand)
        #expect(LaunchOptions(arguments: ["-galleryAppearance", "dark"]).appearance == .dark)
        #expect(LaunchOptions(arguments: ["-galleryAppearance", "light"]).appearance == .light)
        #expect(LaunchOptions(arguments: ["-galleryAppearance", "dim"]).appearance == nil)
        #expect(LaunchOptions(arguments: []).appearance == nil)
        #expect(LaunchOptions(theme: .warm, appearance: .dark).appearance == .dark)
        #expect(GalleryTheme.brand.id == "brand")
        #expect(LaunchOptions(arguments: ["-galleryPage", "rows"]).page == "rows")
        #expect(LaunchOptions(arguments: ["-galleryPage"]).page == nil)
    }

    @MainActor
    @Test func pagesRenderUnderBothThemes() {
        for theme in GalleryTheme.allCases {
            render(GalleryRoot(initialTheme: theme))
            render(GalleryRoot(initialTheme: theme, initialPage: "rows"))
            for page in GalleryPage.all {
                render(NavigationStack { page.view() }.theme(theme.theme).environment(GalleryLanguage.freshChoice()))
            }
        }
    }

    /// Draws a view the way the app shows it, through a hosting controller. `ImageRenderer` can't draw the UIKit-backed
    /// views the pages use, such as `NavigationStack`, and SwiftUI can stop the test process while it tears one down.
    @MainActor
    private func render(_ view: some View) {
        let host = UIHostingController(rootView: view)
        host.view.frame = CGRect(x: 0, y: 0, width: 400, height: 2000)
        host.view.layoutIfNeeded()
        _ = UIGraphicsImageRenderer(bounds: host.view.bounds).image { _ in
            host.view.drawHierarchy(in: host.view.bounds, afterScreenUpdates: true)
        }
    }
}

@MainActor
@Suite("Gallery pages")
struct GalleryPageTests {
    @Test func everyPageHasItsOwnIdentifier() {
        let ids = GalleryPage.all.map(\.id)
        #expect(Set(ids).count == ids.count)
        #expect(ids.first == "theme")
        for id in ids {
            #expect(GalleryPage.named(id)?.id == id)
        }
        #expect(GalleryPage.named("nope") == nil)
    }

    @Test func eachLaunchStartsAtSystem() {
        let first = GalleryLanguage.freshChoice()
        first.code = "ar"
        #expect(GalleryLanguage.freshChoice().code == nil)
    }

    @Test func samplesAnswerInTheLocalesLanguage() {
        #expect(Samples(locale: Locale(identifier: "en")).callAsFunction("Save") == "Save")
        #expect(Samples(locale: Locale(identifier: "es")).callAsFunction("Save") == "Guardar")
        #expect(Samples(locale: Locale(identifier: "ar")).callAsFunction("Save") == "حفظ")
    }
}
