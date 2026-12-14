## .foregroundStyle(role) and .background(role): the theme's colors, which follow light and dark mode as they
## draw.
import std/options
import ../swift

proc colorSwift*(name: string, props: seq[(string, string)]): Option[string] =
  case name
  of "foregroundStyle": some(".foregroundStyle(" & themed(props.prop("color").get(".primary"), "Color") & ")")
  of "background": some(".background(" & themed(props.prop("color").get(".surface"), "Color") & ")")
  else: none(string)

const colorSupport* = """
#if canImport(UIKit)
private typealias PlatformColor = UIColor
#else
private typealias PlatformColor = NSColor
#endif

/// Colors by role, which the theme fills in.
enum StackColor: Int {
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
    convenience init(stackRGB c: UInt32) {
        self.init(red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255,
                  blue: CGFloat(c & 255) / 255, alpha: 1)
    }
}

extension Color {
    /// A theme color. It resolves as it draws, so it follows light and dark mode live.
    static func stack(_ role: StackColor) -> Color {
        #if canImport(UIKit)
        Color(UIColor { traits in
            let t = StackTheme.current
            return UIColor(stackRGB: (traits.userInterfaceStyle == .dark ? t.dark : t.light)[role.rawValue])
        })
        #else
        Color(NSColor(name: nil) { appearance in
            let t = StackTheme.current
            let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(stackRGB: (dark ? t.dark : t.light)[role.rawValue])
        })
        #endif
    }

    /// A theme color from its role's name in a model.
    static func stack(named name: String) -> Color { stack(StackColor(named: name)) }
}
"""
  ## StackColor and Color.stack, which read the theme in use.
