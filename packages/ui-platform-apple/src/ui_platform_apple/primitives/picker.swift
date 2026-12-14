// A picker's selection, bound to the core.
// Read into the generated Swift with the .nim of the same name.

extension Core {
    /// A picker's selection: the value from the model, and choosing sends the core the message that sets `name`.
    /// The core's new state comes back down in the model.
    func selection(_ name: String, _ value: String) -> Binding<String> {
        Binding(get: { value }, set: { self.update(.set(name, $0)) })
    }
}
