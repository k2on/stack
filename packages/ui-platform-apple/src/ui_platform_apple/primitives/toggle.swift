// A toggle's state, bound to the core.
// Read into the generated Swift with the .nim of the same name.

extension Core {
    /// A toggle's state: on when the value from the model is `on`, and switching it sends the core the message that
    /// sets `name` to on or off (none, for no name). The core's new state comes back down in the model.
    func isOn(_ name: String, _ value: String, _ on: String, _ off: String) -> Binding<Bool> {
        Binding(get: { value == on }, set: { if !name.isEmpty { self.update(.set(name, $0 ? on : off)) } })
    }
}
