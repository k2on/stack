## .theme(name): the view in a theme, .stackTheme(name), with the name from the model like any prop.
import std/options
import ../swift

proc themeSwift*(name: string, props: seq[(string, string)]): Option[string] =
  if name != "theme": return none(string)
  some(".stackTheme(" & props.prop("name").get("\"\"") & ")")

const themeNameSupport* = """
/// A view in a theme, by name ("" for the default): its colors and font design for everything inside, rebuilt once
/// when the name changes. The name comes down from the model, like any prop. Light and dark mode need no rebuild,
/// as the colors resolve as they draw.
struct StackThemed: ViewModifier {
    let name: String

    func body(content: Content) -> some View {
        let tokens = StackTheme.use(name)
        content
            .foregroundStyle(Color.stack(.primary))
            .tint(Color.stack(.accent))
            .fontDesign(tokens.design)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.stack(.surface))
            .preferredColorScheme(tokens.colorScheme)
            .id(name)
    }
}

extension View {
    /// The view in the theme with this name; "" is the default.
    func stackTheme(_ name: String) -> some View { modifier(StackThemed(name: name)) }
}

/// The app's root, in the default theme until a view inside names another (see .theme in ui).
struct StackThemeRoot<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View { content().stackTheme("") }
}
"""
  ## StackThemed, .stackTheme and StackThemeRoot.
