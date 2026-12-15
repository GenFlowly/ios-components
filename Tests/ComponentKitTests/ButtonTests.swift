import DesignKit
import Testing
@testable import ComponentKit

@Suite("Action button state")
struct ButtonStateTests {
    @Test func anEnabledButtonTakesTapsAndShowsItsTitle() {
        let state = ButtonState(kind: .primary, isEnabled: true, isLoading: false)
        #expect(state.acceptsTaps)
        #expect(!state.showsSpinner)
    }

    @Test func aLoadingButtonShowsASpinnerAndRefusesTaps() {
        for kind in ActionButton.Kind.allCases {
            let state = ButtonState(kind: kind, isEnabled: true, isLoading: true)
            #expect(!state.acceptsTaps, "\(kind)")
            #expect(state.showsSpinner, "\(kind)")
            #expect(state.palette == ButtonState(kind: kind, isEnabled: true, isLoading: false).palette, "loading keeps the kind's colours: \(kind)")
        }
    }

    @Test func aDisabledButtonRefusesTapsInTheSameQuietGreyForEveryKind() {
        let palettes = ActionButton.Kind.allCases.map { ButtonState(kind: $0, isEnabled: false, isLoading: false).palette }
        #expect(Set(palettes.map(\.fill)) == [.surfaceVariant])
        #expect(Set(palettes.map(\.foreground)) == [.textSecondary])
        #expect(palettes.allSatisfy { $0.border == nil })
        #expect(!ButtonState(kind: .primary, isEnabled: false, isLoading: false).acceptsTaps)
        #expect(!ButtonState(kind: .primary, isEnabled: false, isLoading: true).acceptsTaps)
    }

    @Test(arguments: [
        (ActionButton.Kind.primary, Theme.Colors.Role.primary, Theme.Colors.Role.onPrimary, Theme.Colors.Role?.none),
        (.secondary, .surface, .textPrimary, .border),
        (.destructive, .danger, .onDanger, nil),
    ])
    func eachKindDrawsAPairTheThemeCheckCovers(kind: ActionButton.Kind, fill: Theme.Colors.Role, foreground: Theme.Colors.Role, border: Theme.Colors.Role?) {
        let palette = ButtonState(kind: kind, isEnabled: true, isLoading: false).palette
        #expect(palette == ButtonState.Palette(fill: fill, foreground: foreground, border: border))
        #expect(Theme.Colors.componentPairs.contains(ContrastPair(foreground, on: fill, need: .text)))
    }

    @Test func theDisabledPairIsCoveredToo() {
        #expect(Theme.Colors.componentPairs.contains(ContrastPair(.textSecondary, on: .surfaceVariant, need: .text)))
    }
}

@Suite("Icon button colours")
struct IconButtonPaletteTests {
    @Test(arguments: [
        (IconButton.Kind.plain, true, Theme.Colors.Role.textPrimary, Theme.Colors.Role?.none),
        (.filled, true, .onPrimary, .primary),
        (.destructive, true, .danger, nil),
        (.plain, false, .textSecondary, nil),
        (.destructive, false, .textSecondary, nil),
        (.filled, false, .textSecondary, .surfaceVariant),
    ])
    func eachKindAndStateHasItsColours(kind: IconButton.Kind, isEnabled: Bool, foreground: Theme.Colors.Role, fill: Theme.Colors.Role?) {
        let palette = IconButtonPalette(kind: kind, isEnabled: isEnabled)
        #expect(palette.foreground == foreground)
        #expect(palette.fill == fill)
    }

    @Test func aFilledIconIsAPairTheThemeCheckCovers() {
        #expect(Theme.Colors.componentPairs.contains(ContrastPair(.onPrimary, on: .primary, need: .text)))
    }
}
