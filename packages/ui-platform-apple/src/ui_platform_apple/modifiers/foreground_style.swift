// Theme colors by role, for .foregroundStyle and .background.
// Read into the generated Swift with the .nim of the same name; they read the theme in use (see themes.swift).

/// Colors by role, which the theme fills in.
enum ColorRole: Int {
    case primary, secondary, accent, surface, separator, secondarySurface, selection, bar
}

#if canImport(UIKit)
private typealias PlatformColor = UIColor
#else
private typealias PlatformColor = NSColor
#endif

private extension PlatformColor {
    convenience init(rgb c: UInt32) {
        self.init(red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255,
                  blue: CGFloat(c & 255) / 255, alpha: 1)
    }

    /// The system's color for a role.
    static func system(_ role: ColorRole) -> PlatformColor {
        #if canImport(UIKit)
        switch role {
        case .primary: return .label
        case .secondary: return .secondaryLabel
        case .accent: return .tintColor
        case .surface: return .systemBackground
        case .separator: return .separator
        case .secondarySurface: return .secondarySystemBackground
        case .selection: return .tertiarySystemFill
        case .bar: return .systemBackground
        }
        #else
        switch role {
        case .primary: return .labelColor
        case .secondary: return .secondaryLabelColor
        case .accent: return .controlAccentColor
        case .surface: return .windowBackgroundColor
        case .separator: return .separatorColor
        case .secondarySurface: return .underPageBackgroundColor
        case .selection: return .unemphasizedSelectedContentBackgroundColor
        case .bar: return .windowBackgroundColor
        }
        #endif
    }
}

extension ThemeTokens {
    /// The theme's color for a role, in light and dark mode as it draws, or the system's where the theme leaves it.
    func color(_ role: ColorRole) -> Color {
        // always a color of our own that gives the system's as it draws: the system's accent itself, as a tint, is
        // the tint, which resolves to nothing (controls draw red)
        let light = self.light[role.rawValue], dark = self.dark[role.rawValue]
        #if canImport(UIKit)
        return Color(UIColor { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return c.map { UIColor(rgb: $0) } ?? PlatformColor.system(role).resolvedColor(with: traits)
        })
        #else
        return Color(NSColor(name: nil) { appearance in
            let c = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return c.map { NSColor(rgb: $0) } ?? PlatformColor.system(role)
        })
        #endif
    }
}

/// A theme color by role, for a view's modifiers: the theme in use's (see EnvironmentValues.theme), resolved
/// where it draws, so a new theme redraws it.
struct ThemeColor: ShapeStyle {
    let role: ColorRole

    func resolve(in environment: EnvironmentValues) -> Color { environment.theme.color(role) }
}
