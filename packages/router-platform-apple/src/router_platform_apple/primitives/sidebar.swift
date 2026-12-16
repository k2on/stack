// The path shown as a list's selection, for a sidebar.
// Read into the generated Swift with the .nim of the same name.

extension Core {
    /// The path shown, as a list's selection: a sidebar's. Choosing a row sends the core the message that shows
    /// its page, as its link does.
    var route: Binding<String?> {
        Binding(get: { self.model.path }, set: { if let path = $0 { self.update(.set("router/location", path)) } })
    }
}
