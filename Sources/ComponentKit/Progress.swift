import DesignKit
import SwiftUI

/// Where someone is in a run of steps, counted from 1: "step 2 of 3".
public struct StepProgress: Equatable, Sendable {
    /// How a step shows: behind the current one, the current one, or still to come.
    public enum StepState: Equatable, Sendable {
        case done, current, upcoming
    }

    /// The current step, from 1 to `total`.
    public let step: Int
    /// How many steps there are, at least 1.
    public let total: Int

    /// Out-of-range values are clamped: a total under 1 becomes 1, and the step is kept within 1...total.
    public init(step: Int, of total: Int) {
        self.total = max(1, total)
        self.step = min(max(1, step), self.total)
    }

    public var isFirst: Bool { step == 1 }
    public var isLast: Bool { step == total }

    /// How much of the run is behind the person, 0 on the first step to 1 on the last.
    public var fractionDone: Double {
        total == 1 ? 1 : Double(step - 1) / Double(total - 1)
    }

    /// The step after this one, or nil on the last.
    public var next: StepProgress? { isLast ? nil : StepProgress(step: step + 1, of: total) }

    /// The step before this one, or nil on the first.
    public var previous: StepProgress? { isFirst ? nil : StepProgress(step: step - 1, of: total) }

    /// How step `index` (counted from 1) shows.
    public func state(of index: Int) -> StepState {
        if index < step { return .done }
        if index == step { return .current }
        return .upcoming
    }
}

/// A dot for each step, filled up to the current one. VoiceOver reads "Step 2 of 3". The dots grow with the text
/// size, and stand in a row at least 44 points tall so VoiceOver's focus can land on them.
public struct StepDots: View {
    private let progress: StepProgress
    @Environment(\.theme) private var theme

    public init(_ progress: StepProgress) {
        self.progress = progress
    }

    public var body: some View {
        HStack(spacing: theme.spacing.xs) {
            ForEach(1...progress.total, id: \.self) { index in
                let state = progress.state(of: index)
                Image(systemName: state == .upcoming ? "circle" : "circle.fill")
                    .imageScale(.small)
                    .foregroundStyle(state == .upcoming ? theme.colors.textSecondary : theme.colors.primary)
            }
        }
        .themeFont(.caption)
        .frame(minHeight: 44) // values: minimum tap target, so VoiceOver's focus can land on the dots
        .contentShape(.accessibility, Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(stepText(progress))
    }
}

/// A bar for the bottom of a step-by-step flow, often on top of the keyboard: where the person is, and a button for
/// the next step, which says Done on the last.
public struct StepBar: View {
    private let progress: StepProgress
    private let label: String?
    private let actionTitle: String?
    private let action: () -> Void
    @Environment(\.theme) private var theme

    /// - Parameters:
    ///   - progress: Where the person is.
    ///   - label: Replaces "Step 2 of 3", already localized.
    ///   - actionTitle: Replaces Next and Done, already localized.
    ///   - action: Runs on the button.
    public init(_ progress: StepProgress, label: String? = nil, actionTitle: String? = nil, action: @escaping () -> Void) {
        self.progress = progress
        self.label = label
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        HStack(spacing: theme.spacing.m) {
            Group {
                if let label { Text(label) } else { stepText(progress) }
            }
            .themeFont(.callout)
            .foregroundStyle(theme.colors.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: action) {
                buttonTitle
                    .themeFont(.headline)
                    .foregroundStyle(theme.colors.textPrimary)
                    .frame(minWidth: 44, minHeight: 44) // values: minimum tap target
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, theme.spacing.l)
        .frame(minHeight: 44) // values: minimum tap target
        .background(theme.colors.surface)
        .overlay(alignment: .top) { Divider().overlay(theme.colors.border) }
    }

    private var buttonTitle: Text {
        if let actionTitle {
            return Text(actionTitle)
        }
        return progress.isLast
            ? Text("Done", bundle: .module, comment: "Button at the bottom of a step-by-step flow, on its last step: finishes the flow. Short, under 12 characters.")
            : Text("Next", bundle: .module, comment: "Button at the bottom of a step-by-step flow: goes to the next step. Short, under 12 characters.")
    }
}

/// A sliding segment for work of unknown length, centred in a 44-point row so VoiceOver's focus can land on it. It
/// holds still in the middle when Reduce Motion is on. `label` says what's under way, for VoiceOver, since the bar
/// has no text of its own.
public struct IndeterminateBar: View {
    private let label: String
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var atEnd = false

    /// - Parameter label: What's under way, already localized ("Downloading your notes").
    public init(label: String) {
        self.label = label
    }

    public var body: some View {
        GeometryReader { geometry in
            Capsule()
                .fill(theme.colors.primary)
                .frame(width: geometry.size.width * IndeterminateMotion.segmentShare)
                .frame(maxWidth: .infinity, alignment: IndeterminateMotion.alignment(reduceMotion: reduceMotion, atEnd: atEnd))
        }
        .frame(height: theme.spacing.xs)
        .background(theme.colors.surfaceVariant, in: Capsule())
        .clipShape(Capsule())
        .frame(minHeight: 44) // values: minimum tap target, so VoiceOver's focus can land on the bar
        .contentShape(.accessibility, Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label))
        .accessibilityValue(Text("In progress", bundle: .module, comment: "VoiceOver value while work runs: read after a button's title while its action runs, and after what a moving progress bar is for. Short, under 20 characters."))
        .accessibilityAddTraits(.updatesFrequently)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) {
                atEnd = true
            }
        }
    }
}

/// Where an indeterminate bar's segment sits. It slides between the leading and trailing ends, which swap in
/// right-to-left languages, and holds still in the middle with Reduce Motion.
enum IndeterminateMotion {
    /// The segment's share of the track.
    static let segmentShare: CGFloat = 0.38 // values: a proportion of the track, not a size

    static func alignment(reduceMotion: Bool, atEnd: Bool) -> Alignment {
        if reduceMotion { return .center }
        return atEnd ? .trailing : .leading
    }
}

private func stepText(_ progress: StepProgress) -> Text {
    Text("Step \(progress.step) of \(progress.total)", bundle: .module, comment: "Where someone is in a step-by-step flow, shown in a bar and read by VoiceOver for the step dots. The first number is the current step, the second how many steps there are. Under 24 characters.")
}
