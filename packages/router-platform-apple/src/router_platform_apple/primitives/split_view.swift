// A split view's columns, bound to the data.
// Read into the generated Swift with the .nim of the same name.

extension Core {
    /// A split view's columns shown, from the data (router/sidebarVisibility): all, or the detail only. The sidebar
    /// button sends the core the message that sets them.
    var columns: Binding<NavigationSplitViewVisibility> {
        Binding(get: { self.model.columns == "detailOnly" ? .detailOnly : .all },
                set: { self.update(.set("router/sidebarVisibility", $0 == .detailOnly ? "detailOnly" : "all")) })
    }
}
