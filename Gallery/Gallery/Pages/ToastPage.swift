import ComponentKit
import DesignKit
import SwiftUI

struct ToastPage: View {
    @State private var toast: Toast?
    @State private var undos = 0
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        GalleryScaffold(id: "toast", title: "Toast") {
            GallerySection("Try it") {
                Flow {
                    ActionButton(samples("Delete a note"), kind: .destructive) {
                        toast = .undo(samples("Note deleted"), systemImage: "trash") { undos += 1 }
                    }
                    .accessibilityIdentifier("toast.delete")
                    ActionButton(samples("Save"), kind: .secondary) {
                        toast = Toast(samples("Saved"), systemImage: "checkmark")
                    }
                    .accessibilityIdentifier("toast.save")
                }
                Text(samples("Taps: \(undos)"))
                    .themeFont(.callout)
                    .foregroundStyle(theme.colors.textSecondary)
                    .accessibilityIdentifier("toast.count")
            }
            ToastStates()
        }
        .toast($toast)
    }
}

/// A plain confirmation, one with a symbol, one with Undo, one with an action of its own, and a long message.
struct ToastStates: View {
    @Environment(\.samples) private var samples

    var body: some View {
        StateColumn {
            GallerySection("Plain") {
                ToastView(Toast(samples("Saved")))
            }
            GallerySection("With a symbol") {
                ToastView(Toast(samples("Entries restored from iCloud"), systemImage: "checkmark.icloud"))
            }
            GallerySection("With Undo") {
                ToastView(.undo(samples("Note deleted")) {})
            }
            GallerySection("With an action of its own") {
                ToastView(Toast(samples("Entry archived"), actionTitle: .custom(samples("View"))) {})
            }
            GallerySection("A long message") {
                ToastView(.undo(samples("Three entries and their photos were deleted from this iPhone and iCloud"), systemImage: "trash") {})
            }
        }
    }
}
