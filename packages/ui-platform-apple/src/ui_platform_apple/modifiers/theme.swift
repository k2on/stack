// A view in a theme, for .theme, and the app's root.
// Read into the generated Swift with the .nim of the same name.

/// A view in a theme, by name ("" for the default): its colors and font design for everything inside, rebuilt once
/// when the name changes. The name comes down from the model, like any prop. Light and dark mode need no rebuild,
/// as the colors resolve as they draw.
struct Themed: ViewModifier {
    let name: String

    func body(content: Content) -> some View {
        let tokens = Theme.use(name)
        content
            .foregroundStyle(Color(role: .primary))
            .tint(Color(role: .accent))
            .fontDesign(tokens.design)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .modifier(Surface(painted: tokens.light[ColorRole.surface.rawValue] != nil
                                       || tokens.dark[ColorRole.surface.rawValue] != nil))
            .preferredColorScheme(tokens.colorScheme)
            .id(name)
    }
}

/// The theme's surface color behind the window, for a theme that has one. One that leaves it to the system paints
/// nothing, so the system draws its own materials: a sidebar's glass, the toolbar's. On a Mac it is the window's
/// background, which a sidebar's glass floats over, rather than a fill behind everything.
struct Surface: ViewModifier {
    let painted: Bool

    @ViewBuilder func body(content: Content) -> some View {
        if !painted {
            content
        } else {
            #if os(macOS)
            if #available(macOS 15, *) {
                content.containerBackground(Color(role: .surface), for: .window)
            } else {
                content.background(Color(role: .surface))
            }
            #else
            content.background(Color(role: .surface))
            #endif
        }
    }
}

extension View {
    /// The view in the theme with this name; "" is the default.
    func theme(_ name: String) -> some View { modifier(Themed(name: name)) }
}

/// The app's root, in the default theme until a view inside names another.
struct ThemeRoot<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View { content().theme("") }
}
