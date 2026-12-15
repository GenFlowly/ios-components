import ComponentKit
import DesignKit
import SwiftUI

struct ProgressPage: View {
    @State private var progress = StepProgress(step: 1, of: 3)
    @State private var finished = 0
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        GalleryScaffold(id: "progress", title: "Progress") {
            GallerySection("Try it") {
                VStack(spacing: theme.spacing.m) {
                    StepDots(progress)
                        .accessibilityIdentifier("progress.dots")
                    StepBar(progress) {
                        if let next = progress.next {
                            progress = next
                        } else {
                            progress = StepProgress(step: 1, of: progress.total)
                            finished += 1
                        }
                    }
                    .accessibilityIdentifier("progress.bar")
                    Text(samples("Taps: \(finished)"))
                        .themeFont(.callout)
                        .foregroundStyle(theme.colors.textSecondary)
                        .accessibilityIdentifier("progress.count")
                }
            }
            ProgressStates()
        }
    }
}

/// Step dots on each step, the step bar on a middle step, the last step and with a label of its own, and the
/// indeterminate bar.
struct ProgressStates: View {
    @Environment(\.samples) private var samples
    @Environment(\.theme) private var theme

    var body: some View {
        StateColumn {
            GallerySection("Step dots: first, middle, last, five steps") {
                HStack(spacing: theme.spacing.xl) {
                    StepDots(StepProgress(step: 1, of: 3))
                    StepDots(StepProgress(step: 2, of: 3))
                    StepDots(StepProgress(step: 3, of: 3))
                    StepDots(StepProgress(step: 2, of: 5))
                }
            }
            GallerySection("Step bar: a middle step, the last, a label of its own") {
                VStack(spacing: theme.spacing.m) {
                    StepBar(StepProgress(step: 2, of: 3)) {}
                    StepBar(StepProgress(step: 3, of: 3)) {}
                    StepBar(StepProgress(step: 1, of: 3), label: samples("What did you learn today?"), actionTitle: samples("Skip")) {}
                }
            }
            GallerySection("Indeterminate bar") {
                IndeterminateBar(label: samples("Downloading your entries"))
            }
        }
    }
}
