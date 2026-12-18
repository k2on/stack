// A view in a theme, for .theme, and the app's root.
// Read into the generated Swift with the .nim of the same name.

/// A view in a theme, by name ("" for the default): its accent and font design for everything inside, and its
/// colors for views' own (ThemeColor). It sets no text color, so controls keep their native ones: a toolbar's items
/// the tint, as the system's back button. The name comes down from the model, like any prop, and the theme goes
/// down in the environment (EnvironmentValues.theme), so a new one redraws what it changes in place: nothing is
/// rebuilt, so a split view keeps its columns and toolbar. Light and dark mode come the same way.
struct Themed: ViewModifier {
    let name: String

    func body(content: Content) -> some View {
        let tokens = Theme.tokens(name)
        content
            .tint(tokens.color(.accent))
            .fontDesign(tokens.design)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .modifier(Surface(tokens: tokens))
            .preferredColorScheme(tokens.colorScheme)
            .environment(\.theme, tokens)
    }
}

/// The theme's surface color behind the window, for a theme that has one. One that leaves it to the system paints
/// nothing, so the system draws its own materials: a sidebar's glass, the toolbar's. On a Mac it is the window's
/// background, which a sidebar's glass floats over, rather than a fill behind everything.
struct Surface: ViewModifier {
    let tokens: ThemeTokens

    @ViewBuilder func body(content: Content) -> some View {
        if tokens.light[ColorRole.surface.rawValue] == nil && tokens.dark[ColorRole.surface.rawValue] == nil {
            content
        } else {
            #if os(macOS)
            if #available(macOS 15, *) {
                content.containerBackground(tokens.color(.surface), for: .window)
            } else {
                content.background(tokens.color(.surface))
            }
            #else
            content.background(tokens.color(.surface))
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
