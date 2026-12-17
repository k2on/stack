// The docs app's views written by hand in plain SwiftUI, with none of the generated code or the theme around
// them, for CI to build beside the app on macOS and iOS: what looks different in the app but not here comes from us.
import SwiftUI

@main
struct PlainApp: App {
    var body: some Scene {
        WindowGroup("Plain") { ContentView() }
    }
}

struct ContentView: View {
    @State private var path: String? = "/"
    @State private var theme = "standard"
    /// PLAIN_VARIANT, in CI's experiments on macOS: what to change about the sidebar (see `variant`).
    let variant = ProcessInfo.processInfo.environment["PLAIN_VARIANT"] ?? "base"
    var pages: [String] {
        let pages = ["button", "hstack", "picker", "spacer", "text", "toggle", "vstack"]
        return variant == "long" ? (1...6).flatMap { n in pages.map { "\($0)\(n)" } } : pages
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $path) {
                ForEach(pages, id: \.self) { page in
                    NavigationLink(page, value: "/" + page)
                }
            }
            .listStyle(.sidebar)
            .modifier(Variant(name: variant))
        } detail: {
            VStack(alignment: .leading, spacing: 0) {
                Text("Stack")
                Text("Views as data, drawn natively on each platform.")
            }
            .navigationTitle("Stack")
            .frame(maxWidth: 700, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .toolbar {
                if variant != "notoolbar" { ToolbarItem {
                    Menu {
                        Picker("Theme", selection: $theme) {
                            Text("Standard").tag("standard")
                            Text("Mono").tag("mono")
                        }
                        .pickerStyle(.inline)
                    } label: {
                        Text(theme == "mono" ? "Mono" : "Standard")
                    }
                } }
            }
        }
        .modifier(SplitVariant(name: variant))
    }
}

/// The sidebar list's experiments, for the white band at its top behind the traffic lights on macOS 26.
struct Variant: ViewModifier {
    let name: String
    func body(content: Content) -> some View {
        if #available(macOS 26, iOS 26, *) {
            switch name {
            case "edge": content.scrollEdgeEffectHidden(true, for: .top)
            case "edgeall": content.scrollEdgeEffectHidden(true, for: .all)
            case "soft": content.scrollEdgeEffectStyle(.soft, for: .top)
            case "nobackground": content.scrollContentBackground(.hidden)
            case "ignoretop": content.ignoresSafeArea(edges: .top)
            default: content
            }
        } else {
            content
        }
    }
}

/// The split view's.
struct SplitVariant: ViewModifier {
    let name: String
    func body(content: Content) -> some View {
        if #available(macOS 26, iOS 26, *) {
            switch name {
            case "toolbarbg": content.toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
            default: content
            }
        } else {
            content
        }
    }
}

