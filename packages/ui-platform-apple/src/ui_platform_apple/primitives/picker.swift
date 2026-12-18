// A picker's selection, bound to the core.
// Read into the generated Swift with the .nim of the same name.

extension Core {
    /// A picker's selection: the value from the model, and choosing sends the core the message that sets `name`.
    /// The core's new state comes back down in the model.
    func selection(_ name: String, _ value: String) -> Binding<String> {
        Binding(get: { value }, set: { self.update(.set(name, $0)) })
    }
}

extension EnvironmentValues {
    /// Whether pickers are drawn as tabs (.pickerStyle(tabs)), which isn't one of SwiftUI's styles.
    @Entry var stackPickerTabs = false
}

/// A picker: SwiftUI's Picker, but in the tabs style, a row of its options, each its label's icon and title,
/// nothing behind them, the chosen one's in the primary color and underlined, the others' in the secondary, a
/// line under them all (as shadcn's tabs). Each option is a plain button that chooses it; VoiceOver has the
/// Picker itself. Where an option's tag can't be read (before macOS 15 and iOS 18), the Picker, segmented.
struct StackPicker<Content: View>: View {
    let label: String
    let selection: Binding<String>
    @ViewBuilder let content: Content
    @Environment(\.stackPickerTabs) private var tabs

    init(_ label: String, selection: Binding<String>, @ViewBuilder content: () -> Content) {
        self.label = label
        self.selection = selection
        self.content = content()
    }

    var body: some View {
        if tabs, #available(macOS 15, iOS 18, *) {
            HStack(spacing: 20) {
                ForEach(subviews: content) { option in
                    let value = option.containerValues.tag(for: String.self)
                    let chosen = value == selection.wrappedValue
                    Button {
                        if let value { selection.wrappedValue = value }
                    } label: {
                        option
                            .labelStyle(.titleAndIcon)
                            .padding(.vertical, 6)
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(chosen ? Color.primary : Color.clear).frame(height: 2)
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(chosen ? Color.primary : Color.secondary)
                }
            }
            .overlay(alignment: .bottom) { Divider() }
            .accessibilityRepresentation {
                Picker(label, selection: selection) { content }
            }
        } else if tabs {
            Picker(label, selection: selection) { content }.pickerStyle(.segmented)
        } else {
            Picker(label, selection: selection) { content }
        }
    }
}
