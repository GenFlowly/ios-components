import DesignKit
import SwiftUI
import TestKit
import Testing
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
    }

    @MainActor
    @Test func pagesRenderUnderBothThemes() {
        for theme in GalleryTheme.allCases {
            _ = ImageRenderer(content: GalleryRoot(initialTheme: theme)).uiImage
            _ = ImageRenderer(content: ThemePage().theme(theme.theme).frame(width: 400, height: 2000)).uiImage
        }
    }
}
