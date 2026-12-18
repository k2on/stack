// A split view's columns, bound to the data.
// Read into the generated Swift with the .nim of the same name.

extension Core {
    /// A split view's columns shown, from the data (router/sidebarVisibility): all, or the detail only. The sidebar
    /// button sends the core the message that sets them.
    var columns: Binding<NavigationSplitViewVisibility> {
        Binding(get: { self.model.columns == "detailOnly" ? .detailOnly : .all },
                set: { self.update(.set("router/sidebarVisibility", $0 == .detailOnly ? "detailOnly" : "all")) })
    }

    /// The column a split view shows on a phone, from the data (router/compactColumn): the page, or the list. Its
    /// back button sends the core the message that shows the list; the page stays the one at the path.
    var compactColumn: Binding<NavigationSplitViewColumn> {
        Binding(get: { self.model.compact == "sidebar" ? .sidebar : .detail },
                set: { self.update(.set("router/compactColumn", $0 == .sidebar ? "sidebar" : "detail")) })
    }
}

/// A split view's page: as it is where it fits, and in a ScrollView where it's taller than its column, as a web
/// page scrolls, so a reader reaches all of it.
struct ScrollingPage<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
    }
}
