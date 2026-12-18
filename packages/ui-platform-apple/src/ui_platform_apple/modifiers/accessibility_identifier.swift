// .accessibilityIdentifier, and the frame it names.
// Read into the generated Swift with the .nim of the same name.

extension View {
    /// SwiftUI's .accessibilityIdentifier; in a debug build, also where the view is in its window, so the fact
    /// server can take its screenshot (see FactServer and Screenshots).
    func identified(_ identifier: String) -> some View {
        #if DEBUG
        accessibilityIdentifier(identifier)
            .background(GeometryReader { geometry in
                let frame = geometry.frame(in: .global)
                Color.clear
                    .onAppear { Screenshots.frames[identifier] = frame }
                    .onChange(of: frame) { _, frame in Screenshots.frames[identifier] = frame }
                    .onDisappear { Screenshots.frames[identifier] = nil }
                    // a view of its own for each identifier: a view whose identifier changes, as the same box on
                    // another page, has its frame under the new one, wherever the box is
                    .id(identifier)
            })
        #else
        accessibilityIdentifier(identifier)
        #endif
    }
}
