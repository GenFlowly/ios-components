import DesignKit
import SnapshotTesting
import SwiftUI
import Testing
import UIKit
@testable import Gallery

/// The configurations every component is compared in: light, dark, the largest accessibility text size, and right
/// to left.
enum SnapshotConfiguration: String, CaseIterable {
    case light, dark, largestText, rightToLeft

    var traits: UITraitCollection {
        switch self {
        case .light: UITraitCollection(userInterfaceStyle: .light)
        case .dark: UITraitCollection(userInterfaceStyle: .dark)
        case .largestText: UITraitCollection(traitsFrom: [.init(userInterfaceStyle: .light), .init(preferredContentSizeCategory: .accessibilityExtraExtraExtraLarge)])
        case .rightToLeft: UITraitCollection(traitsFrom: [.init(userInterfaceStyle: .light), .init(layoutDirection: .rightToLeft)])
        }
    }

    var layoutDirection: LayoutDirection { self == .rightToLeft ? .rightToLeft : .leftToRight }
    var colorScheme: ColorScheme { self == .dark ? .dark : .light }
    var dynamicTypeSize: DynamicTypeSize { self == .largestText ? .accessibility5 : .large }
}

/// Compares a view with its reference images under both test themes in every configuration: 8 images per call,
/// stored in `__Snapshots__` next to the test. A missing reference is recorded on the first run; set
/// `SNAPSHOT_TESTING_RECORD=never` (CI sets `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=never`) to fail instead.
@MainActor
func assertComponentSnapshots<V: View>(
    of view: V,
    named name: String,
    width: CGFloat = 390,
    fileID: StaticString = #fileID,
    file filePath: StaticString = #filePath,
    testName: String = #function,
    line: UInt = #line,
    column: UInt = #column
) {
    for theme in GalleryTheme.allCases {
        for configuration in SnapshotConfiguration.allCases {
            // The environment carries the configuration while the image is measured; the traits carry it to UIKit.
            let hosted = view
                .padding()
                .frame(width: width)
                .fixedSize(horizontal: false, vertical: true)
                .background(theme.theme.colors.background)
                .environment(\.layoutDirection, configuration.layoutDirection)
                .environment(\.colorScheme, configuration.colorScheme)
                .environment(\.dynamicTypeSize, configuration.dynamicTypeSize)
                .theme(theme.theme)
                // The app and this bundle each link their own copy of DesignKit (UA-213), so the theme is also set
                // through the app's copy, the one the components read.
                .galleryEnvironment(theme)
            // Text at the largest sizes measures short on a first layout now and then; lay it out once first.
            let warmUp = UIHostingController(rootView: hosted)
            _ = warmUp.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
            assertSnapshot(
                of: hosted,
                as: .image(precision: 0.995, perceptualPrecision: 0.98, layout: .sizeThatFits, traits: configuration.traits),
                named: "\(name)-\(theme.rawValue)-\(configuration.rawValue)",
                fileID: fileID, file: filePath, testName: testName, line: line, column: column
            )
        }
    }
}
