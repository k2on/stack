// The path shown as a list's selection, for a sidebar.
// Read into the generated Swift with the .nim of the same name.

extension Core {
    /// The path shown, as a list's selection: a sidebar's. Choosing a row sends the core the message that shows
    /// its page, as its link does. The home page, "/", is no row's, so it is no selection: nothing is highlighted
    /// there, and an iPhone, whose split view shows the list while nothing is chosen, starts on it. Its Back, which
    /// clears the selection, goes home.
    var route: Binding<String?> {
        Binding(get: { self.model.path == "/" ? nil : self.model.path },
                set: { self.update(.set("router/location", $0 ?? "/")) })
    }
}
