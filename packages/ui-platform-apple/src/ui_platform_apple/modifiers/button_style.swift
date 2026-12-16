extension View {
    /// The button style named in the model: borderless, or the platform's usual one.
    @ViewBuilder func buttonStyle(named name: String) -> some View {
        switch name {
        case "borderless": buttonStyle(.borderless)
        default: buttonStyle(.automatic)
        }
    }
}
