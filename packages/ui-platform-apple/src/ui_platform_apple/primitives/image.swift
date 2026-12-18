// Where an image comes from, and how many pixels it has to a point.
// Read into the generated Swift with the .nim of the same name.

enum ImageSource {
    /// The source's URL: a relative one is the app's site's (appSite, which the app is written with), as a page's
    /// images are its site's on the web.
    static func url(_ source: String) -> URL? {
        URL(string: source, relativeTo: appSite)?.absoluteURL
    }

    /// The pixels to a point its name gives, as Apple names them: 2 for name@2x.png, else 1.
    static func scale(_ source: String) -> CGFloat {
        guard let at = source.range(of: #"@[0-9]+x\.[A-Za-z]+$"#, options: .regularExpression) else { return 1 }
        return CGFloat(Int(source[at].dropFirst().prefix { $0.isNumber }) ?? 1)
    }
}

/// An image's source, or its dark one, if it has one, when the color scheme is dark.
struct ColorSchemed<Content: View>: View {
    let source: String
    let dark: String
    @ViewBuilder let content: (String) -> Content
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        content(scheme == .dark && !dark.isEmpty ? dark : source)
    }
}

/// An image's place while it loads: nothing. A debug build counts the images loading, so the fact server's
/// screenshots wait for them (see Screenshots).
struct ImageLoading: View {
    var body: some View {
        #if DEBUG
        Color.clear.frame(width: 0, height: 0)
            .onAppear { Screenshots.loading += 1 }
            .onDisappear { Screenshots.loading -= 1 }
        #else
        Color.clear.frame(width: 0, height: 0)
        #endif
    }
}
