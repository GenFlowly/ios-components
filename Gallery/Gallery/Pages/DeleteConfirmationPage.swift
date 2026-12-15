import ComponentKit
import DesignKit
import SwiftUI

/// The first Delete fails, as if offline, so the error state shows; the second succeeds and says so with a toast.
struct DeleteConfirmationPage: View {
    @State private var asking = false
    @State private var phase = DeletePhase.asking
    @State private var attempts = 0
    @State private var toast: Toast?
    @Environment(\.samples) private var samples

    var body: some View {
        GalleryScaffold(id: "deleteConfirmation", title: "Delete confirmation") {
            GallerySection("Try it") {
                ActionButton(samples("Delete a note"), kind: .destructive) {
                    phase = .asking
                    asking = true
                }
                .accessibilityIdentifier("deleteConfirmation.open")
            }
            DeleteConfirmationStates()
        }
        .deleteConfirmation(isPresented: $asking, title: samples("Delete this note?"), message: samples("The note and its photos are deleted from all your devices."), phase: phase) {
            phase = .deleting
            attempts += 1
            Task {
                try? await Task.sleep(for: .seconds(1))
                if attempts == 1 {
                    phase = .failed(samples("You’re offline. Connect and try again."))
                } else {
                    asking = false
                    toast = Toast(samples("Note deleted"), systemImage: "trash")
                }
            }
        }
        .toast($toast)
    }
}

/// Asking, deleting, and after a failed attempt, each on the surface a sheet gives it.
struct DeleteConfirmationStates: View {
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        StateColumn {
            GallerySection("Asking") { card(.asking) }
            GallerySection("Deleting") { card(.deleting) }
            GallerySection("Failed") { card(.failed(samples("You’re offline. Connect and try again."))) }
        }
    }

    private func card(_ phase: DeletePhase) -> some View {
        DeleteConfirmation(title: samples("Delete this note?"), message: samples("The note and its photos are deleted from all your devices."), phase: phase, onCancel: {}, onDelete: {})
            .padding(theme.spacing.l)
            .background(theme.colors.surface, in: RoundedRectangle(cornerRadius: theme.radii.l, style: .continuous))
    }
}
