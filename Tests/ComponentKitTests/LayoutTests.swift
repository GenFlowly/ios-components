import CoreGraphics
import SwiftUI
import Testing
@testable import ComponentKit

@Suite("Flow layout line breaking")
struct FlowArrangementTests {
    /// Fixed sizes, ignoring the width offered, except a view wider than the line, which wraps to it and grows taller.
    private func arrange(_ widths: [CGFloat], width: CGFloat?, heights: [CGFloat]? = nil, spacing: CGFloat = 10, lineSpacing: CGFloat = 5) -> FlowArrangement {
        FlowArrangement(count: widths.count, width: width, spacing: spacing, lineSpacing: lineSpacing) { index, offered in
            let height = heights?[index] ?? 20
            if let offered, widths[index] > offered {
                return CGSize(width: offered, height: height * (widths[index] / offered).rounded(.up))
            }
            return CGSize(width: widths[index], height: height)
        }
    }

    @Test func viewsThatFitShareALine() {
        let flow = arrange([30, 40, 20], width: 200)
        #expect(flow.lineCount == 1)
        #expect(flow.placements.map(\.frame.minX) == [0, 40, 90])
        #expect(flow.size == CGSize(width: 110, height: 20))
    }

    @Test func theFirstViewThatDoesNotFitStartsTheNextLine() {
        let flow = arrange([60, 60, 60, 60], width: 140)
        #expect(flow.placements.map(\.line) == [0, 0, 1, 1])
        #expect(flow.placements.map(\.frame.origin) == [CGPoint(x: 0, y: 0), CGPoint(x: 70, y: 0), CGPoint(x: 0, y: 25), CGPoint(x: 70, y: 25)])
        #expect(flow.size == CGSize(width: 130, height: 45))
    }

    @Test func spacingCountsWhenDecidingWhetherAViewFits() {
        #expect(arrange([50, 50], width: 109).lineCount == 2)
        #expect(arrange([50, 50], width: 110).lineCount == 1)
    }

    @Test func aViewWiderThanTheLineGetsALineOfItsOwnAtTheLineWidth() {
        let flow = arrange([30, 300, 30], width: 100)
        #expect(flow.placements.map(\.line) == [0, 1, 2])
        #expect(flow.placements[1].frame.size == CGSize(width: 100, height: 60))
        #expect(flow.size == CGSize(width: 100, height: 20 + 5 + 60 + 5 + 20))
    }

    @Test func aViewThatStaysTooWideIsCutToTheLine() {
        let flow = FlowArrangement(count: 1, width: 50, spacing: 0, lineSpacing: 0) { _, _ in CGSize(width: 80, height: 10) }
        #expect(flow.placements[0].frame.width == 50)
    }

    @Test func eachViewIsCentredOnItsLine() {
        let flow = arrange([30, 30], width: 200, heights: [40, 20])
        #expect(flow.placements.map(\.frame.minY) == [0, 10])
        #expect(flow.size.height == 40)
    }

    @Test func noWidthPutsEverythingOnOneLine() {
        let flow = arrange([300, 300, 300], width: nil)
        #expect(flow.lineCount == 1)
        #expect(flow.size.width == 920)
    }

    @Test func nothingTakesNoSpace() {
        let flow = arrange([], width: 100)
        #expect(flow.lineCount == 0)
        #expect(flow.size == .zero)
    }
}

@Suite("Rows")
struct RowLayoutTests {
    @Test func rowsStackOnlyAtAccessibilitySizes() {
        for size in DynamicTypeSize.allCases {
            #expect(RowLayout(dynamicTypeSize: size).stacks == size.isAccessibilitySize, "\(size)")
        }
        #expect(!RowLayout(dynamicTypeSize: .xxxLarge).stacks)
        #expect(RowLayout(dynamicTypeSize: .accessibility1).stacks)
    }

    /// A text row gives VoiceOver its title as the label and its value as the value; a row of other views joins them.
    @MainActor
    @Test func aTextValueRowSpeaksItsTitleAndValueApart() {
        let row = ValueRow("版本", value: "1.0")
        #expect(row.spoken?.label == "版本")
        #expect(row.spoken?.value == "1.0")
        #expect(ValueRow(label: { Image(systemName: "icloud") }, value: { Text(verbatim: "On") }).spoken == nil)
    }
}
