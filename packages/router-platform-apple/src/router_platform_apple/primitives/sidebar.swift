// The path shown as a list's selection, for a sidebar.
// Read into the generated Swift with the .nim of the same name.

extension Core {
    /// The path shown, as a list's selection: a sidebar's. Choosing a row sends the core the message that shows
    /// its page, as its link does, and on a phone the page over the list (router's navigate). The path is the page
    /// on every platform: a phone's back button shows the list (Core.compactColumn) and leaves it, so while the
    /// list is shown there nothing is chosen, as the list clears its selection then, and nothing is highlighted. A
    /// Mac shows both columns, so its row stays chosen.
    var route: Binding<String?> {
        Binding(get: {
                    #if os(macOS)
                    return self.model.path
                    #else
                    return self.model.compact == "sidebar" ? nil : self.model.path
                    #endif
                },
                set: { path in
                    guard let path else { return }
                    self.update(Msg(facts: Msg.set("router/location", path).facts +
                                           Msg.set("router/compactColumn", "detail").facts))
                })
    }
}
