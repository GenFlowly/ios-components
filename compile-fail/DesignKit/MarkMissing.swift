// expect: extra argument 'isMissing' in call
import DesignKit
import SwiftUI

// Only the library can make the missing-theme stand-in.
let theme = Theme(colors: Theme.missing.colors, fonts: Theme.missing.fonts, spacing: Theme.missing.spacing, radii: Theme.missing.radii, isMissing: false)
