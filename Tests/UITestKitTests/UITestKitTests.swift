import CoreGraphics
import Testing
import XCTest
@testable import UITestKit

@Suite("Walk configurations")
struct WalkConfigurationTests {
    @Test func walkOnlyPicksConfigurationsByName() {
        #expect(WalkMatrix.standard(only: "hi, ar", part: nil).map(\.description) == ["hi", "ar"])
        #expect(WalkMatrix.standard(only: "", part: nil).count == 12)
        #expect(WalkMatrix.unknownNames(in: "hi, klingon,bounded-strings") == ["klingon"])
        #expect(WalkMatrix.unknownNames(in: "light,dark,light-largest-text,zh-Hans,hi,es").isEmpty)
    }

    /// CI splits the walk across jobs with WALK_PART; the parts together are the whole walk, each configuration once.
    @Test(arguments: [1, 2, 3, 5, 12, 13])
    func thePartsOfTheWalkCoverItOnce(_ count: Int) {
        let whole = WalkMatrix.standard(only: nil, part: nil).map(\.description)
        let parts = (1...count).map { WalkMatrix.standard(only: nil, part: "\($0)/\(count)").map(\.description) }
        #expect(parts.flatMap { $0 } == whole)
        #expect(parts.map(\.count).max()! - parts.map(\.count).min()! <= 1)
    }

    @Test func aPartIsReadAsPartOfCount() {
        #expect(WalkMatrix.parsePart("1/2")! == (1, 2))
        #expect(WalkMatrix.parsePart(" 2 / 2 ")! == (2, 2))
        #expect(WalkMatrix.parsePart("3/2") == nil)
        #expect(WalkMatrix.parsePart("0/2") == nil)
        #expect(WalkMatrix.parsePart("half") == nil)
        #expect(WalkMatrix.standard(only: nil, part: "1/2").map(\.description) == ["light", "dark", "light-largest-text", "zh-Hans", "hi", "es"])
        #expect(WalkMatrix.standard(only: "hi,ar,ja", part: "2/2").map(\.description) == ["ar", "ja"])
    }

    @Test func theStandardMatrixCoversAppearancesTextSizeLanguagesAndBoundedStrings() {
        let matrix = WalkMatrix.standard(only: nil, part: nil)
        #expect(matrix.map(\.description) == [
            "light", "dark", "light-largest-text",
            "zh-Hans", "hi", "es", "bn", "fr", "ar", "pt-BR", "ja", "bounded-strings",
        ])
        #expect(WalkMatrix.languages.count == 9)
    }

    @Test func launchArgumentsSetLanguageLocaleTextSizeAndBrackets() {
        #expect(WalkConfiguration().launchArguments == ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"])
        #expect(WalkConfiguration(language: "ar").launchArguments == ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"])
        #expect(WalkConfiguration(largestText: true).launchArguments.suffix(2) == ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        #expect(WalkConfiguration(boundedStrings: true).launchArguments.suffix(2) == ["-NSSurroundLocalizedStrings", "YES"])
    }

    @Test(arguments: [("zh-Hans", "zh_CN"), ("pt-BR", "pt_BR"), ("hi", "hi_IN"), ("bn", "bn_IN"), ("es", "es_ES"), ("fr", "fr_FR"), ("ja", "ja_JP"), ("de-CH", "de_CH")])
    func eachLanguageGetsItsLocale(language: String, locale: String) {
        #expect(WalkConfiguration.locale(for: language) == locale)
    }

    @Test func namesDescribeTheConfiguration() {
        #expect(WalkConfiguration(appearance: .dark, language: "ja").description == "ja-dark")
        #expect(WalkConfiguration(appearance: .dark, largestText: true).description == "dark-largest-text")
    }
}

@Suite("Audit filter")
struct AuditFilterTests {
    let window = CGRect(x: 0, y: 0, width: 402, height: 874)

    @Test func contrastOnFullyVisibleTextIsReported() {
        let finding = AuditFinding(kind: .contrast, frame: CGRect(x: 16, y: 300, width: 200, height: 20))
        #expect(!AuditFilter.isSystemOwned(finding, in: AuditScene(window: window)))
    }

    @Test func contrastOnHiddenTextIsSetAside() {
        let scene = AuditScene(window: window, tabBar: CGRect(x: 0, y: 790, width: 402, height: 84), navigationBar: CGRect(x: 0, y: 62, width: 402, height: 54), keyboard: CGRect(x: 0, y: 500, width: 402, height: 374))
        for frame in [
            CGRect(x: 16, y: 860, width: 200, height: 30), // off the bottom of the window
            CGRect(x: 16, y: 10, width: 200, height: 20), // under the status bar
            CGRect(x: 16, y: 520, width: 200, height: 20), // behind the keyboard
            CGRect(x: 16, y: 760, width: 200, height: 20), // in the tab bar's fade
            CGRect(x: 16, y: 140, width: 200, height: 20), // in the navigation bar's fade
        ] {
            #expect(AuditFilter.isSystemOwned(AuditFinding(kind: .contrast, frame: frame), in: scene), "\(frame)")
        }
    }

    @Test func systemBarsAndTheKeyboardOwnTheirFindings() {
        let bar = CGRect(x: 0, y: 62, width: 402, height: 54)
        #expect(AuditFilter.isSystemOwned(AuditFinding(kind: .dynamicType, frame: CGRect(x: 350, y: 70, width: 40, height: 30)), in: AuditScene(window: window, navigationBar: bar)))
        #expect(AuditFilter.isSystemOwned(AuditFinding(kind: .elementDetection, frame: .zero, hasElement: false), in: AuditScene(window: window, tabBar: CGRect(x: 0, y: 790, width: 402, height: 84))))
        #expect(!AuditFilter.isSystemOwned(AuditFinding(kind: .elementDetection, frame: .zero, hasElement: false), in: AuditScene(window: window)))
        #expect(AuditFilter.isSystemOwned(AuditFinding(kind: .contrast, frame: .zero, hasElement: false), in: AuditScene(window: window, tabBar: CGRect(x: 0, y: 790, width: 402, height: 84))))
        #expect(AuditFilter.isSystemOwned(AuditFinding(kind: .contrast, frame: .zero, hasElement: false), in: AuditScene(window: window)))
        #expect(!AuditFilter.isSystemOwned(AuditFinding(kind: .contrast, frame: CGRect(x: 16, y: 300, width: 200, height: 20)), in: AuditScene(window: window)))
        #expect(AuditFilter.isSystemOwned(AuditFinding(kind: .hitRegion, frame: .zero, detail: "<TUIPredictionView>"), in: AuditScene(window: window)))
        #expect(AuditFilter.isSystemOwned(AuditFinding(kind: .hitRegion, frame: CGRect(x: 10, y: 600, width: 30, height: 30)), in: AuditScene(window: window, keyboard: CGRect(x: 0, y: 500, width: 402, height: 374))))
        #expect(!AuditFilter.isSystemOwned(AuditFinding(kind: .hitRegion, frame: CGRect(x: 10, y: 300, width: 30, height: 30)), in: AuditScene(window: window)))
    }

    @Test func aFindingDescribesItsElement() {
        let finding = AuditFinding(kind: .textClipped, frame: CGRect(x: 1, y: 2, width: 3, height: 4), label: "Save", identifier: "save", summary: "Text clipped", detail: "detail")
        #expect(finding.description == "textClipped: Text clipped | detail — 'save' 'Save' (1.0, 2.0, 3.0, 4.0)")
        #expect(AuditFinding(kind: .other, frame: .zero, hasElement: false).description.hasSuffix("no element"))
    }

    @Test(arguments: [
        (XCUIAccessibilityAuditType.contrast, AuditFinding.Kind.contrast), (.elementDetection, .elementDetection), (.hitRegion, .hitRegion),
        (.sufficientElementDescription, .sufficientElementDescription), (.dynamicType, .dynamicType), (.textClipped, .textClipped),
        (.trait, .trait), (.all, .other),
    ])
    func auditTypesMapToKinds(type: XCUIAccessibilityAuditType, kind: AuditFinding.Kind) {
        #expect(AuditedUITestCase.kind(of: type) == kind)
    }
}

@Suite("Tall scripts")
struct TallScriptTests {
    private func finding(_ kind: AuditFinding.Kind, _ label: String) -> AuditFinding {
        AuditFinding(kind: kind, frame: CGRect(x: 0, y: 0, width: 40, height: 24), hasElement: true, label: label,
                     identifier: "", summary: "", detail: "")
    }

    @Test func clippingAndContrastOnDevanagariOrBengaliAreSetAside() {
        #expect(AuditFilter.isTallScriptMisread(finding(.textClipped, "बिल्ड"), language: "hi"))
        #expect(AuditFilter.isTallScriptMisread(finding(.textClipped, "পরীক্ষা"), language: "bn"))
        #expect(AuditFilter.isTallScriptMisread(finding(.contrast, "পরবর্তী"), language: "bn"))
        #expect(!AuditFilter.isTallScriptMisread(finding(.textClipped, "Build"), language: "hi"))
        #expect(!AuditFilter.isTallScriptMisread(finding(.textClipped, "إصدار"), language: "ar"))
        #expect(!AuditFilter.isTallScriptMisread(finding(.contrast, "Next"), language: "bn"))
        #expect(!AuditFilter.isTallScriptMisread(finding(.dynamicType, "बिल्ड"), language: "hi"))
        #expect(AuditFilter.isSystemOwned(finding(.contrast, "পরবর্তী"), in: AuditScene(window: CGRect(x: 0, y: 0, width: 400, height: 800)), language: "bn"))
    }

    /// Clipped text the audit can't tie to an element has no label to read the script from, so the walk's language
    /// decides.
    @Test func clippingWithNoElementIsSetAsideOnlyInHindiAndBengaliWalks() {
        let unnamed = AuditFinding(kind: .textClipped, frame: .zero, hasElement: false)
        #expect(AuditFilter.isTallScriptMisread(unnamed, language: "hi"))
        #expect(AuditFilter.isTallScriptMisread(unnamed, language: "bn"))
        #expect(!AuditFilter.isTallScriptMisread(unnamed, language: "en"))
        #expect(!AuditFilter.isTallScriptMisread(unnamed, language: "ar"))
        let scene = AuditScene(window: CGRect(x: 0, y: 0, width: 400, height: 800))
        #expect(!AuditFilter.isSystemOwned(unnamed, in: scene))
    }
}

@Suite("Japanese wrapping")
struct JapaneseWrapTests {
    private let window = CGRect(x: 0, y: 0, width: 402, height: 874)

    private func clipped(_ detail: String) -> AuditFinding {
        AuditFinding(kind: .textClipped, frame: CGRect(x: 32, y: 220, width: 162, height: 19), label: "日本語（iPhoneの設定）",
                     detail: detail)
    }

    @Test func aPredictedClipInTheJapaneseWalkIsSetAside() {
        let predicted = clipped("Text of this SwiftUI.AccessibilityNode may be clipped at larger Dynamic Type sizes.")
        #expect(AuditFilter.isJapaneseWrapMisread(predicted, language: "ja"))
        #expect(AuditFilter.isSystemOwned(predicted, in: AuditScene(window: window), language: "ja"))
        #expect(!AuditFilter.isJapaneseWrapMisread(predicted, language: "zh-Hans"))
        #expect(!AuditFilter.isSystemOwned(predicted, in: AuditScene(window: window), language: "en"))
    }

    @Test func textClippedAtTheWalksOwnSizeIsStillReported() {
        let now = clipped("Text of this SwiftUI.AccessibilityNode is clipped.")
        #expect(!AuditFilter.isJapaneseWrapMisread(now, language: "ja"))
        let contrast = AuditFinding(kind: .contrast, frame: .zero, detail: "larger Dynamic Type sizes")
        #expect(!AuditFilter.isJapaneseWrapMisread(contrast, language: "ja"))
    }
}

@Suite("Audit retries")
struct AuditRetryTests {
    @Test func onlyTheAuditTimeoutIsRetried() {
        #expect(AuditedUITestCase.isTimeout(NSError(domain: "com.apple.xcode.xctest.accessibilityAudit", code: -56)))
        #expect(!AuditedUITestCase.isTimeout(NSError(domain: "com.apple.xcode.xctest.accessibilityAudit", code: -1)))
        #expect(AuditedUITestCase.isTimeout(NSError(domain: "com.apple.dt.XCTest.XCTFuture", code: 1000)))
        #expect(!AuditedUITestCase.isTimeout(NSError(domain: "com.apple.dt.XCTest.XCTFuture", code: 1)))
        #expect(!AuditedUITestCase.isTimeout(NSError(domain: "other", code: -56)))
        #expect(AuditedUITestCase.auditAttempts == 3)
    }
}

@Suite("Hardcoded text")
struct HardcodedTextTests {
    @Test func bracketedTextPassesAndBareTextIsNamed() {
        let offenders = HardcodedText.offenders(in: [
            ("save", "[# Save #]"),
            ("title", "Settings"),
            ("", "Untitled"),
            ("user.name", "Ada Lovelace"),
            ("count", "42"),
            ("blank", "  "),
        ], ignoringPrefixes: ["user."])
        #expect(offenders == ["'Settings' (title)", "'Untitled'"])
    }

    @Test func unboundedTextInsideAMergedLabelIsNamed() {
        let offenders = HardcodedText.offenders(in: [
            ("items.empty", "[# No items yet #], Items you add stay on this iPhone., [# Add an item. #]"),
            ("row", "[# Stage #], [# local #]"),
            ("count", "[# Items #], 3"),
        ], ignoringPrefixes: ["user."])
        #expect(offenders == ["'Items you add stay on this iPhone.' (items.empty)"])
    }

    @Test func languagesNamedInThemselvesAreNeverHardcoded() {
        #expect(HardcodedText.languageNames.count == 9)
        for name in ["English", "Español", "Français", "日本語", "العربية", "हिन्दी", "বাংলা", "Português (Brasil)"] {
            #expect(HardcodedText.languageNames.contains(name), "\(name) in \(HardcodedText.languageNames)")
        }
        let offenders = HardcodedText.offenders(in: [
            ("settings.language", "[# Language #], Español"),
            ("languagePicker.ja", "日本語"),
            ("languagePicker.system", "[# System #], [# English, from your iPhone #]"),
            ("greeting", "English muffins"),
        ], ignoringPrefixes: ["user."])
        #expect(offenders == ["'muffins' (greeting)"])
    }
}

@Suite("Finding log")
struct FindingLogTests {
    @Test func keepsEveryFindingInOrder() {
        let log = FindingLog()
        log.append("a")
        log.append("b")
        #expect(log.items == ["a", "b"])
    }
}
