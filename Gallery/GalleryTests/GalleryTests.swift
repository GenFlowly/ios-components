import Testing
@testable import Gallery

@MainActor
@Test func galleryRootBuilds() {
    _ = GalleryRoot().body
}
