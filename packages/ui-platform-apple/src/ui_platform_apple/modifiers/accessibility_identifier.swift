// .accessibilityIdentifier, and the frame it names.
// Read into the generated Swift with the .nim of the same name.

extension View {
    /// SwiftUI's .accessibilityIdentifier; in a debug build, also where the view is in its window, so the fact
    /// server can take its screenshot (see FactServer and Screenshots).
    func identified(_ identifier: String) -> some View {
        #if DEBUG
        accessibilityIdentifier(identifier).framed(identifier)
        #else
        accessibilityIdentifier(identifier)
        #endif
    }

    /// In a debug build, where the view is in its window, under the key, for the fact server (see Screenshots):
    /// an identified view's, and a tagged button's under "tag:" and its value, where a screenshot's pointer goes.
    @ViewBuilder func framed(_ key: String) -> some View {
        #if DEBUG
        background(GeometryReader { geometry in
                let frame = geometry.frame(in: .global)
                Color.clear
                    .onAppear { Screenshots.frames[key] = frame }
                    .onChange(of: frame) { _, frame in Screenshots.frames[key] = frame }
                    .onDisappear { Screenshots.frames[key] = nil }
                    // a view of its own for each identifier: a view whose identifier changes, as the same box on
                    // another page, has its frame under the new one, wherever the box is
                    .id(key)
            })
        #else
        self
        #endif
    }
}
