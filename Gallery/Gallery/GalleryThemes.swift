import DesignKit
import SwiftUI

/// Two deliberately different test themes, built the way an app builds its own: a palette in the asset catalog
/// (`Warm/…` copied from TIL, `Brand/…` copied from Unbiase AI), mapped to the library's roles here. Every
/// component must look right under both. Brand's dark `onPrimary`, `onSecondary`, `onDanger` and `textSecondary`
/// differ from Unbiase AI's, whose values fail WCAG AA in dark.
enum GalleryTheme: String, CaseIterable, Identifiable {
    case warm, brand

    var id: String { rawValue }

    var theme: Theme {
        switch self {
        case .warm: .warm
        case .brand: .brand
        }
    }
}

extension Theme {
    static let warm = Theme(
        colors: .palette("Warm"),
        fonts: Fonts(
            largeTitle: .system(.largeTitle, design: .rounded, weight: .bold),
            title: .system(.title, design: .rounded, weight: .bold),
            headline: .system(.headline),
            body: .system(.body),
            callout: .system(.subheadline),
            caption: .system(.caption, weight: .medium),
            label: .system(.caption, weight: .bold)
        ),
        spacing: Scale(xs: 4, s: 8, m: 12, l: 16, xl: 24),
        radii: Scale(xs: 6, s: 8, m: 9, l: 18, xl: 24)
    )

    static let brand = Theme(
        colors: .palette("Brand"),
        fonts: Fonts(
            largeTitle: .system(.largeTitle, weight: .semibold),
            title: .system(.title2, weight: .semibold),
            headline: .system(.headline, weight: .medium),
            body: .system(.body),
            callout: .system(.callout),
            caption: .system(.caption),
            // Caption, where Unbiase AI has caption 2: the theme check refuses caption 2, which Apple's audit reports
            // as only partly following Dynamic Type.
            label: .system(.caption, weight: .medium)
        ),
        spacing: Scale(xs: 4, s: 8, m: 12, l: 16, xl: 24),
        radii: Scale(xs: 4, s: 4, m: 6, l: 10, xl: 14)
    )
}

extension Theme.Colors {
    /// Every role read from `<palette>/<role>` in the gallery's asset catalog.
    static func palette(_ name: String) -> Theme.Colors {
        func role(_ role: Role) -> Color { Color("\(name)/\(role.rawValue)") }
        return Theme.Colors(
            primary: role(.primary), onPrimary: role(.onPrimary), secondary: role(.secondary), onSecondary: role(.onSecondary),
            background: role(.background), surface: role(.surface), surfaceVariant: role(.surfaceVariant),
            textPrimary: role(.textPrimary), textSecondary: role(.textSecondary), border: role(.border), focus: role(.focus),
            success: role(.success), warning: role(.warning), danger: role(.danger), onDanger: role(.onDanger)
        )
    }
}

extension View {
    /// Sets a test theme from the gallery app's own code. The app and its test bundle each link a copy of DesignKit,
    /// and each copy reads only the theme set through it, so tests that draw the app's views set it here as well.
    func galleryTheme(_ theme: GalleryTheme) -> some View {
        self.theme(theme.theme)
    }
}
