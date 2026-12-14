// A picker's selection, bound to the app.
// Read into the generated Swift by picker.nim, in apps that use a picker; they export stack_select.

@_silgen_name("stack_select") private func stackSelect(_ name: UnsafePointer<CChar>, _ value: UnsafePointer<CChar>)

/// A picker's selection: the value from the model, and choosing sends the app the message that sets `name`
/// (see exportSelect). The app's new state comes back down in the model.
func stackSelection(_ name: String, _ value: String) -> Binding<String> {
    Binding(get: { value }, set: { stackSelect(name, $0) })
}
