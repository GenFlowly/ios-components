import CoreGraphics
import DesignKit
import SwiftUI
import Testing
@testable import ComponentKit

@Suite("Step progress")
struct StepProgressTests {
    @Test func countsStepsFromOne() {
        let progress = StepProgress(step: 2, of: 3)
        #expect(progress.step == 2)
        #expect(progress.total == 3)
        #expect(!progress.isFirst)
        #expect(!progress.isLast)
        #expect((1...3).map(progress.state(of:)) == [.done, .current, .upcoming])
    }

    @Test func outOfRangeValuesAreClamped() {
        #expect(StepProgress(step: 0, of: 3) == StepProgress(step: 1, of: 3))
        #expect(StepProgress(step: 9, of: 3) == StepProgress(step: 3, of: 3))
        #expect(StepProgress(step: 1, of: 0).total == 1)
        #expect(StepProgress(step: -2, of: -5) == StepProgress(step: 1, of: 1))
    }

    @Test func firstAndLast() {
        #expect(StepProgress(step: 1, of: 3).isFirst)
        #expect(StepProgress(step: 3, of: 3).isLast)
        let single = StepProgress(step: 1, of: 1)
        #expect(single.isFirst && single.isLast)
    }

    @Test func fractionDoneRunsFromZeroToOne() {
        #expect(StepProgress(step: 1, of: 3).fractionDone == 0)
        #expect(StepProgress(step: 2, of: 3).fractionDone == 0.5)
        #expect(StepProgress(step: 3, of: 3).fractionDone == 1)
        #expect(StepProgress(step: 1, of: 1).fractionDone == 1)
    }

    @Test func nextAndPreviousStopAtTheEnds() {
        #expect(StepProgress(step: 1, of: 3).next == StepProgress(step: 2, of: 3))
        #expect(StepProgress(step: 3, of: 3).next == nil)
        #expect(StepProgress(step: 3, of: 3).previous == StepProgress(step: 2, of: 3))
        #expect(StepProgress(step: 1, of: 3).previous == nil)
    }
}

@Suite("Indeterminate bar")
struct IndeterminateMotionTests {
    @Test func theSegmentSlidesBetweenTheEndsOrHoldsInTheMiddle() {
        #expect(IndeterminateMotion.alignment(reduceMotion: false, atEnd: false) == .leading)
        #expect(IndeterminateMotion.alignment(reduceMotion: false, atEnd: true) == .trailing)
        #expect(IndeterminateMotion.alignment(reduceMotion: true, atEnd: false) == .center)
        #expect(IndeterminateMotion.alignment(reduceMotion: true, atEnd: true) == .center)
    }

    @Test func theSegmentIsLessThanHalfTheTrack() {
        #expect(IndeterminateMotion.segmentShare > 0)
        #expect(IndeterminateMotion.segmentShare < 0.5)
    }
}

@MainActor
@Suite("Toast")
struct ToastTests {
    @Test func aToastWithAnActionStaysLongerAndLongerStillWithVoiceOver() {
        let plain = Toast("Saved")
        let undo = Toast.undo("Deleted") {}
        #expect(plain.duration(voiceOverRunning: false) == .seconds(4))
        #expect(undo.duration(voiceOverRunning: false) == .seconds(7))
        #expect(plain.duration(voiceOverRunning: true) == .seconds(8))
        #expect(undo.duration(voiceOverRunning: true) == .seconds(14))
        #expect(plain.duration(voiceOverRunning: false) < undo.duration(voiceOverRunning: false))
        #expect(undo.duration(voiceOverRunning: false) < undo.duration(voiceOverRunning: true))
    }

    @Test func undoUsesTheLibraryTitleAndRunsTheAction() {
        let undone = Flag()
        let toast = Toast.undo("Deleted", systemImage: "trash") { undone.isSet = true }
        #expect(toast.actionTitle == .undo)
        #expect(toast.systemImage == "trash")
        #expect(toast.message == "Deleted")
        toast.action?()
        #expect(undone.isSet)
    }

    @Test func aCustomActionKeepsItsTitle() {
        let toast = Toast("Archived", actionTitle: .custom("View")) {}
        #expect(toast.actionTitle == .custom("View"))
        #expect(toast.action != nil)
        #expect(Toast("Saved").action == nil)
        #expect(Toast("Saved").actionTitle == nil)
    }

    @Test func eachToastIsItsOwn() {
        let first = Toast("Saved")
        let second = Toast("Saved")
        #expect(first != second)
        #expect(first == first)
    }
}

@Suite("Delete phase")
struct DeletePhaseTests {
    @Test func askingAllowsBothButtons() {
        #expect(DeletePhase.asking.canCancel)
        #expect(!DeletePhase.asking.isDeleting)
        #expect(DeletePhase.asking.error == nil)
    }

    @Test func deletingLocksTheConfirmation() {
        #expect(!DeletePhase.deleting.canCancel)
        #expect(DeletePhase.deleting.isDeleting)
        #expect(DeletePhase.deleting.error == nil)
    }

    @Test func aFailureShowsWhyAndLetsThePersonTryAgainOrCancel() {
        let failed = DeletePhase.failed("You're offline.")
        #expect(failed.error == "You're offline.")
        #expect(failed.canCancel)
        #expect(!failed.isDeleting)
    }
}

@Suite("Status pill")
struct StatusPillLookTests {
    @Test func everyKindButNeutralHasASymbol() {
        for kind in StatusPill.Kind.allCases {
            #expect((StatusPillLook(kind: kind).symbol == nil) == (kind == .neutral), "\(kind)")
        }
    }

    @Test func symbolsUseColoursTheThemeCheckCoversOnTheSurface() {
        for kind in StatusPill.Kind.allCases {
            let role = StatusPillLook(kind: kind).symbolColor
            let covered = Theme.Colors.componentPairs.contains { $0.foreground == role && $0.background == .surface }
            #expect(covered, "\(kind): \(role)")
        }
        #expect(StatusPillLook(kind: .positive).symbolColor == .success)
        #expect(StatusPillLook(kind: .warning).symbolColor == .warning)
        #expect(StatusPillLook(kind: .negative).symbolColor == .danger)
    }
}

@MainActor
private final class Flag {
    var isSet = false
}
