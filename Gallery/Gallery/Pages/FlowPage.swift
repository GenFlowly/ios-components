import ComponentKit
import DesignKit
import SwiftUI

struct FlowPage: View {
    var body: some View {
        GalleryScaffold(id: "flow", title: "Flow layout") {
            FlowStates()
        }
    }
}

/// Chips that wrap, choice buttons that wrap, a chip wider than the line, and the wider spacing steps.
struct FlowStates: View {
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        StateColumn {
            GallerySection("Chips") {
                Flow {
                    ForEach([samples("Tired"), samples("Interrupted"), samples("Too ambitious"), samples("Forgot"), samples("Ran out of time"), samples("Other")], id: \.self) { cause in
                        chip(cause)
                    }
                }
            }
            GallerySection("Choice buttons") {
                Flow(spacing: .s, lineSpacing: .s) {
                    ActionButton(samples("Yes"), kind: .secondary) {}
                    ActionButton(samples("Partly"), kind: .secondary) {}
                    ActionButton(samples("No"), kind: .secondary) {}
                }
            }
            GallerySection("A chip wider than the line") {
                Flow {
                    chip(samples("Tired"))
                    chip(samples("Spent the whole afternoon on a call that should have been an email, so nothing else got done"))
                    chip(samples("Other"))
                }
            }
            GallerySection("Wider spacing") {
                Flow(spacing: .l, lineSpacing: .m) {
                    StatusPill(samples("Connected"), kind: .positive)
                    StatusPill(samples("Not set up"))
                    StatusPill(samples("Expires soon"), kind: .warning)
                    StatusPill(samples("Key refused"), kind: .negative)
                }
            }
        }
    }

    private func chip(_ text: String) -> some View {
        Text(text)
            .themeFont(.callout)
            .foregroundStyle(theme.colors.textPrimary)
            .padding(.horizontal, theme.spacing.m)
            .padding(.vertical, theme.spacing.xs)
            .overlay(RoundedRectangle(cornerRadius: theme.radii.l, style: .continuous).strokeBorder(theme.colors.border))
    }
}
