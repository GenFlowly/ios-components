import DesignKit
import SwiftUI

/// Lays views out along a line and wraps to a new line when the next one doesn't fit, like words in a sentence:
/// chips, tags, choice buttons. Each line's views are centred on it. A view wider than the line is offered the full
/// line width, so long text wraps inside it instead of overflowing. Lines run right to left in right-to-left
/// languages.
///
/// Use `Flow` to space the views with theme steps; use this directly where a `Layout` is needed, such as
/// `AnyLayout`, with spacing from the theme.
public struct FlowLayout: Layout {
    public var spacing: CGFloat
    public var lineSpacing: CGFloat

    /// - Parameters:
    ///   - spacing: Between views on a line, from the theme (`theme.spacing.s`).
    ///   - lineSpacing: Between lines, from the theme.
    public init(spacing: CGFloat, lineSpacing: CGFloat) {
        self.spacing = spacing
        self.lineSpacing = lineSpacing
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let arrangement = arrange(width: proposal.width, subviews: subviews)
        return CGSize(width: proposal.width ?? arrangement.size.width, height: arrangement.size.height)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for placement in arrange(width: bounds.width, subviews: subviews).placements {
            let origin = CGPoint(x: bounds.minX + placement.frame.minX, y: bounds.minY + placement.frame.minY)
            subviews[placement.index].place(at: origin, proposal: ProposedViewSize(placement.frame.size))
        }
    }

    private func arrange(width: CGFloat?, subviews: Subviews) -> FlowArrangement {
        FlowArrangement(count: subviews.count, width: width, spacing: spacing, lineSpacing: lineSpacing) { index, width in
            subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
        }
    }
}

/// Views on wrapping lines, spaced with the theme's spacing steps.
public struct Flow<Content: View>: View {
    private let spacing: Theme.Scale.Step
    private let lineSpacing: Theme.Scale.Step
    private let content: Content
    @Environment(\.theme) private var theme

    /// - Parameters:
    ///   - spacing: The theme step between views on a line.
    ///   - lineSpacing: The theme step between lines.
    public init(spacing: Theme.Scale.Step = .s, lineSpacing: Theme.Scale.Step = .s, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.lineSpacing = lineSpacing
        self.content = content()
    }

    public var body: some View {
        FlowLayout(spacing: theme.spacing[spacing], lineSpacing: theme.spacing[lineSpacing]) {
            content
        }
    }
}

/// Where a flow layout puts each view: views fill a line in order and the first that doesn't fit starts the next.
/// Measured through a closure, so the line breaking is tested without views.
struct FlowArrangement: Equatable {
    struct Placement: Equatable {
        let index: Int
        let line: Int
        let frame: CGRect
    }

    let placements: [Placement]
    /// The space the lines take: the widest line, and every line with the spacing between.
    let size: CGSize

    /// - Parameters:
    ///   - count: How many views there are.
    ///   - width: The line width; nil places everything on one line.
    ///   - measure: A view's size, given its index and the width offered: nil for its natural size, or the line
    ///     width when its natural size is wider.
    init(count: Int, width: CGFloat?, spacing: CGFloat, lineSpacing: CGFloat, measure: (Int, CGFloat?) -> CGSize) {
        let limit = width ?? .infinity
        var lines: [[(index: Int, size: CGSize)]] = []
        var current: [(index: Int, size: CGSize)] = []
        var used: CGFloat = 0
        for index in 0..<count {
            var size = measure(index, nil)
            if size.width > limit {
                size = measure(index, limit)
                size.width = min(size.width, limit)
            }
            let needed = current.isEmpty ? size.width : used + spacing + size.width
            if needed > limit, !current.isEmpty {
                lines.append(current)
                current = []
                used = size.width
            } else {
                used = needed
            }
            current.append((index, size))
        }
        if !current.isEmpty {
            lines.append(current)
        }

        var placements: [Placement] = []
        var y: CGFloat = 0
        var widest: CGFloat = 0
        for (number, line) in lines.enumerated() {
            let height = line.map(\.size.height).max() ?? 0
            var x: CGFloat = 0
            for item in line {
                let frame = CGRect(x: x, y: y + (height - item.size.height) / 2, width: item.size.width, height: item.size.height)
                placements.append(Placement(index: item.index, line: number, frame: frame))
                x += item.size.width + spacing
            }
            widest = max(widest, x - spacing)
            y += height + (number < lines.count - 1 ? lineSpacing : 0)
        }
        self.placements = placements
        size = CGSize(width: widest, height: y)
    }

    /// How many lines the views take.
    var lineCount: Int { (placements.map(\.line).max() ?? -1) + 1 }
}
