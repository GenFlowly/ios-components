import DesignKit
import SwiftUI
import Testing
@testable import Gallery

@MainActor
@Suite("Theme snapshots")
struct ThemeSnapshotTests {
    /// A few role pairings and text roles, so a change to how the theme reaches views shows as a picture.
    @Test func roleSwatchesMatchTheirReferences() {
        assertComponentSnapshots(of: RoleSwatches(), named: "swatches")
    }
}

private struct RoleSwatches: View {
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.s) {
            ForEach([ContrastPair(.textPrimary, on: .surface, need: .text), ContrastPair(.onPrimary, on: .primary, need: .text), ContrastPair(.onDanger, on: .danger, need: .text)], id: \.self) { pair in
                Text(verbatim: pair.description)
                    .themeFont(.body)
                    .foregroundStyle(theme.colors[pair.foreground])
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(theme.spacing.m)
                    .background(theme.colors[pair.background], in: RoundedRectangle(cornerRadius: theme.radii.m))
            }
            Text(verbatim: "headline").themeFont(.headline).foregroundStyle(theme.colors.textPrimary)
            Text(verbatim: "caption").themeFont(.caption).foregroundStyle(theme.colors.textSecondary)
        }
    }
}
