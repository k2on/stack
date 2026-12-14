// Theme colors by role, for .foregroundStyle and .background.
// Read into the generated Swift by color.nim; it reads the theme in use (see themes.swift).

#if canImport(UIKit)
private typealias PlatformColor = UIColor
#else
private typealias PlatformColor = NSColor
#endif

/// Colors by role, which the theme fills in.
enum ColorRole: Int {
    case primary, secondary, accent, surface

    init(named name: String) {
        switch name {
        case "secondary": self = .secondary
        case "accent": self = .accent
        case "surface": self = .surface
        default: self = .primary
        }
    }
}

private extension PlatformColor {
    convenience init(rgb c: UInt32) {
        self.init(red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255,
                  blue: CGFloat(c & 255) / 255, alpha: 1)
    }
}

extension Color {
    /// A theme color. It resolves as it draws, so it follows light and dark mode live.
    init(role: ColorRole) {
        #if canImport(UIKit)
        self.init(UIColor { traits in
            let t = Theme.current
            return UIColor(rgb: (traits.userInterfaceStyle == .dark ? t.dark : t.light)[role.rawValue])
        })
        #else
        self.init(NSColor(name: nil) { appearance in
            let t = Theme.current
            let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(rgb: (dark ? t.dark : t.light)[role.rawValue])
        })
        #endif
    }

    /// A theme color from its role's name in a model.
    init(roleNamed name: String) { self.init(role: ColorRole(named: name)) }
}
