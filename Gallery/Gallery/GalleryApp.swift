import SwiftUI

@main
struct GalleryApp: App {
    var body: some Scene {
        WindowGroup {
            GalleryRoot()
        }
    }
}

/// Every component of the library, one page each. Pages are added as components land.
struct GalleryRoot: View {
    var body: some View {
        NavigationStack {
            List {}
                .navigationTitle(Text(verbatim: "Gallery"))
                .accessibilityIdentifier("gallery.list")
        }
    }
}
