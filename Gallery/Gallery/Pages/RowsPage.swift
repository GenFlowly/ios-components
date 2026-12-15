import ComponentKit
import DesignKit
import SwiftUI

struct RowsPage: View {
    @State private var reminders = true
    @State private var sort = "date"
    @State private var opened = 0
    @Environment(\.samples) private var samples

    var body: some View {
        GalleryScaffold(id: "rows", title: "Rows") {
            GallerySection("Try it") {
                RowGroup(samples("Settings"), footer: samples("Taps: \(opened)")) {
                    ToggleRow(samples("Daily reminder"), description: samples("A nudge at 9 pm to write today’s entry"), isOn: $reminders)
                        .accessibilityIdentifier("rows.toggle")
                    LinkRow(samples("Language"), value: "English", systemImage: "globe") { opened += 1 }
                        .accessibilityIdentifier("rows.link")
                    OptionRow(samples("Newest first"), isSelected: sort == "date") { sort = "date" }
                        .accessibilityIdentifier("rows.option.date")
                    OptionRow(samples("By title"), isSelected: sort == "title") { sort = "title" }
                        .accessibilityIdentifier("rows.option.title")
                }
            }
            RowStates()
        }
    }
}

/// Every row in every state: values, switches on, off and disabled, links with and without a value, and a picker.
struct RowStates: View {
    @Environment(\.samples) private var samples

    var body: some View {
        StateColumn {
            GallerySection("Value") {
                RowGroup {
                    ValueRow(samples("Version"), value: "1.0 (42)")
                    ValueRow(samples("Storage used"), value: samples("1.2 GB of 5 GB"))
                    ValueRow {
                        Label(samples("iCloud"), systemImage: "icloud")
                    } value: {
                        StatusPill(samples("Up to date"), kind: .positive)
                    }
                }
            }
            GallerySection("Switch: on, off, disabled") {
                RowGroup {
                    ToggleRow(samples("Daily reminder"), isOn: .constant(true))
                    ToggleRow(samples("Sound"), description: samples("Plays a chime when a reminder arrives"), isOn: .constant(false))
                    ToggleRow(samples("Sync with iCloud"), description: samples("Sign in to iCloud to turn this on"), isOn: .constant(false))
                        .disabled(true)
                }
            }
            GallerySection("Link") {
                RowGroup {
                    LinkRow(samples("Language"), value: "Español") {}
                    LinkRow(samples("Privacy"), systemImage: "hand.raised") {}
                    LinkRow(samples("Export all your entries as a file"), value: samples("Never")) {}
                }
            }
            GallerySection("Picker") {
                RowGroup(samples("Appearance"), footer: samples("System follows the iPhone’s setting.")) {
                    OptionRow(samples("System"), detail: samples("Light right now"), isSelected: true) {}
                    OptionRow(samples("Light"), isSelected: false) {}
                    OptionRow(samples("Dark"), isSelected: false) {}
                }
            }
        }
    }
}
