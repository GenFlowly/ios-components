import ComponentKit
import DesignKit
import SwiftUI

struct StatusPillPage: View {
    var body: some View {
        GalleryScaffold(id: "statusPill", title: "Status pill") {
            StatusPillStates()
        }
    }
}

/// Every kind, a long status, and pills beside a title as a settings card has them.
struct StatusPillStates: View {
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        StateColumn {
            GallerySection("Kinds") {
                Flow {
                    StatusPill(samples("Connected"), kind: .positive)
                    StatusPill(samples("Not set up"), kind: .neutral)
                    StatusPill(samples("Expires soon"), kind: .warning)
                    StatusPill(samples("Key refused"), kind: .negative)
                    StatusPill(samples("Set by your organisation"), kind: .locked)
                }
            }
            GallerySection("A long status") {
                StatusPill(samples("Waiting for the first sync to finish on this iPhone"), kind: .warning)
            }
            GallerySection("Beside a title") {
                Flow(spacing: .s, lineSpacing: .xs) {
                    Text(samples("Web search"))
                        .themeFont(.headline)
                        .foregroundStyle(theme.colors.textPrimary)
                    StatusPill(samples("Connected"), kind: .positive)
                    StatusPill(samples("Default"))
                }
            }
        }
    }
}
