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

    var traits: UITraitCollection { UITraitCollection { apply(to: &$0) } }

    var layoutDirection: LayoutDirection { self == .rightToLeft ? .rightToLeft : .leftToRight }
    var colorScheme: ColorScheme { self == .dark ? .dark : .light }
    var dynamicTypeSize: DynamicTypeSize { self == .largestText ? .accessibility5 : .large }

    /// Sets the configuration's traits on a trait collection, or on a view controller's trait overrides.
    func apply(to traits: inout some UIMutableTraits) {
        traits.userInterfaceStyle = self == .dark ? .dark : .light
        if self == .largestText { traits.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge }
        if self == .rightToLeft { traits.layoutDirection = .rightToLeft }
    }
}

/// Compares a view with its reference images under both test themes in every configuration: 8 images per call,
/// stored in `__Snapshots__` next to the test. A missing reference is recorded on the first run; set
/// `SNAPSHOT_TESTING_RECORD=never` (CI sets `TEST_RUNNER_SNAPSHOT_TESTING_RECORD=never`) to fail instead. References
/// come from CI's simulator: run the nightly workflow by hand with "record" on, and commit its "snapshots" artifact.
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
    guard let window = snapshotWindow else {
        Issue.record("The screenshots draw through a window, and the test host has no window scene to make one in.")
        return
    }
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
            // Text at the largest sizes measures short on a first layout now and then; lay it out once first.
            let warmUp = UIHostingController(rootView: hosted)
            _ = warmUp.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
            assertSnapshot(
                of: windowImage(of: hosted, width: width, configuration: configuration, in: window),
                as: .image(precision: 0.995, perceptualPrecision: 0.98),
                named: "\(name)-\(theme.rawValue)-\(configuration.rawValue)",
                fileID: fileID, file: filePath, testName: testName, line: line, column: column
            )
        }
    }
}

/// The window screenshots are drawn through, apart from the app's own window and the windows other tests open.
@MainActor
private let snapshotWindow: UIWindow? = UIApplication.shared.connectedScenes
    .compactMap { $0 as? UIWindowScene }
    .first
    .map { scene in
        let window = UIWindow(windowScene: scene)
        window.isHidden = false
        return window
    }

/// The tallest part of a view drawn at once. One draw over about 8,000 pixels tall comes back empty.
private let bandHeight: CGFloat = 2048

/// Draws a view the way the app draws it: hosted in a window and drawn with `drawHierarchy`. Drawing the hosted view's
/// layer on its own, as `Snapshotting.image` does, puts short lines just outside both ends of a capsule, which the
/// screen never shows. The view is drawn a band at a time, each band through a cut-out no taller than `bandHeight`,
/// which sits off the window's edges so the window's safe area doesn't reach it. `drawHierarchyInKeyWindow` draws the
/// same way, but all at once and in whichever window is key. Animations hold still at their start, so a spinner draws
/// the same every time.
@MainActor
private func windowImage(
    of view: some View, width: CGFloat, configuration: SnapshotConfiguration, in window: UIWindow
) -> UIImage {
    let host = UIHostingController(rootView: view)
    host.safeAreaRegions = []
    configuration.apply(to: &host.traitOverrides)
    let size = host.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
    let offscreen = window.bounds.width + window.bounds.height
    let cutOut = UIView(frame: CGRect(x: offscreen, y: offscreen, width: size.width, height: min(size.height, bandHeight)))
    cutOut.clipsToBounds = true
    cutOut.layer.speed = 0
    let root = UIViewController()
    root.view.addSubview(cutOut)
    root.addChild(host)
    cutOut.addSubview(host.view)
    host.view.frame = CGRect(origin: .zero, size: size)
    host.didMove(toParent: root)
    window.rootViewController = root
    defer { window.rootViewController = nil }
    host.view.layoutIfNeeded()
    let format = UIGraphicsImageRendererFormat(for: configuration.traits)
    return UIGraphicsImageRenderer(size: size, format: format).image { _ in
        for top in stride(from: 0, to: size.height, by: bandHeight) {
            cutOut.frame.size.height = min(bandHeight, size.height - top)
            host.view.frame.origin.y = -top
            cutOut.drawHierarchy(in: CGRect(origin: CGPoint(x: 0, y: top), size: cutOut.bounds.size), afterScreenUpdates: true)
        }
    }
}
