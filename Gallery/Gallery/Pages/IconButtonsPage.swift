import ComponentKit
import DesignKit
import SwiftUI

struct IconButtonsPage: View {
    @State private var taps = 0
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        GalleryScaffold(id: "iconButtons", title: "Icon buttons") {
            GallerySection("Try it") {
                HStack(spacing: theme.spacing.m) {
                    IconButton(systemImage: "plus", label: samples("Add an entry"), kind: .filled) { taps += 1 }
                        .accessibilityIdentifier("iconButtons.add")
                    Text(samples("Taps: \(taps)"))
                        .themeFont(.callout)
                        .foregroundStyle(theme.colors.textSecondary)
                        .accessibilityIdentifier("iconButtons.count")
                }
            }
            IconButtonStates()
        }
    }
}

/// Each kind of icon button, ready and disabled.
struct IconButtonStates: View {
    @Environment(\.samples) private var samples

    var body: some View {
        StateColumn {
            GallerySection("Plain, filled, destructive") {
                Flow {
                    IconButton(systemImage: "square.and.arrow.up", label: samples("Share")) {}
                    IconButton(systemImage: "plus", label: samples("Add an entry"), kind: .filled) {}
                    IconButton(systemImage: "trash", label: samples("Delete"), kind: .destructive) {}
                    IconButton(image: Image(systemName: "xmark"), label: samples("Close")) {}
                }
            }
            GallerySection("Disabled") {
                Flow {
                    IconButton(systemImage: "square.and.arrow.up", label: samples("Share")) {}.disabled(true)
                    IconButton(systemImage: "plus", label: samples("Add an entry"), kind: .filled) {}.disabled(true)
                    IconButton(systemImage: "trash", label: samples("Delete"), kind: .destructive) {}.disabled(true)
                }
            }
        }
    }
}
