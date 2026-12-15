import ComponentKit
import DesignKit
import SwiftUI

struct ButtonsPage: View {
    @State private var saving = false
    @State private var saves = 0
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        GalleryScaffold(id: "buttons", title: "Buttons") {
            GallerySection("Try it") {
                ActionButton(samples("Save"), isLoading: saving) {
                    saving = true
                    Task {
                        try? await Task.sleep(for: .seconds(1))
                        saving = false
                        saves += 1
                    }
                }
                .accessibilityIdentifier("buttons.save")
                Text(samples("Taps: \(saves)"))
                    .themeFont(.callout)
                    .foregroundStyle(theme.colors.textSecondary)
                    .accessibilityIdentifier("buttons.count")
            }
            ButtonStates()
        }
    }
}

/// Every kind of button: ready, loading and disabled, side by side and across the width, and a title that wraps.
struct ButtonStates: View {
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        StateColumn {
            ForEach(ActionButton.Kind.allCases, id: \.self) { kind in
                GallerySection(kind.rawValue.capitalized + ": ready, loading, disabled") {
                    Flow {
                        ActionButton(title(kind), kind: kind) {}
                        ActionButton(title(kind), kind: kind, isLoading: true) {}
                        ActionButton(title(kind), kind: kind) {}.disabled(true)
                    }
                }
            }
            GallerySection("Across the width") {
                VStack(spacing: theme.spacing.s) {
                    ActionButton(samples("Continue"), fillsWidth: true) {}
                    ActionButton(samples("Not now"), kind: .secondary, fillsWidth: true) {}
                }
            }
            GallerySection("A title that wraps") {
                ActionButton(samples("Download every entry from iCloud to this iPhone"), fillsWidth: true) {}
            }
        }
    }

    private func title(_ kind: ActionButton.Kind) -> String {
        switch kind {
        case .primary: samples("Save")
        case .secondary: samples("Not now")
        case .destructive: samples("Delete")
        }
    }
}
