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
            .background(Color(role: .surface))
            .preferredColorScheme(tokens.colorScheme)
            .id(name)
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
