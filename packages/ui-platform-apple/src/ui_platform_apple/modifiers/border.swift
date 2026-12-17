extension View {
    /// A line on the edges given, inside the view's bounds, in the platform's separator color, as SwiftUI's border
    /// is on every edge.
    func edgeBorder(_ edges: Edge.Set) -> some View {
        overlay(alignment: .top) { if edges.contains(.top) { BorderLine(vertical: false) } }
            .overlay(alignment: .bottom) { if edges.contains(.bottom) { BorderLine(vertical: false) } }
            .overlay(alignment: .leading) { if edges.contains(.leading) { BorderLine(vertical: true) } }
            .overlay(alignment: .trailing) { if edges.contains(.trailing) { BorderLine(vertical: true) } }
    }
}

/// A line a pixel across, as long as its edge.
struct BorderLine: View {
    let vertical: Bool
    @Environment(\.displayScale) private var scale

    var body: some View {
        #if canImport(UIKit)
        let color = Color(uiColor: .separator)
        #else
        let color = Color(nsColor: .separatorColor)
        #endif
        Rectangle().fill(color).frame(width: vertical ? 1 / scale : nil, height: vertical ? nil : 1 / scale)
    }
}
