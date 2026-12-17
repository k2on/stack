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
    let pages = ["button", "hstack", "picker", "spacer", "text", "toggle", "vstack"]

    var body: some View {
        NavigationSplitView {
            List(selection: $path) {
                ForEach(pages, id: \.self) { page in
                    NavigationLink(page, value: "/" + page)
                }
            }
            .listStyle(.sidebar)
            .noTopEdgeEffect()
        } detail: {
            VStack(alignment: .leading, spacing: 0) {
                Text("Stack")
                Text("Views as data, drawn natively on each platform.")
            }
            .navigationTitle("Stack")
            .frame(maxWidth: 700, alignment: .leading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .toolbar {
                ToolbarItem {
                    Menu {
                        Picker("Theme", selection: $theme) {
                            Text("Standard").tag("standard")
                            Text("Mono").tag("mono")
                        }
                        .pickerStyle(.inline)
                    } label: {
                        Text(theme == "mono" ? "Mono" : "Standard")
                    }
                }
            }
        }
    }
}

extension View {
    /// An experiment: the sidebar's top scroll edge effect (macOS 26's scroll pocket) hidden, to see if it is the
    /// white band behind the traffic lights.
    @ViewBuilder func noTopEdgeEffect() -> some View {
        if #available(macOS 26, iOS 26, *) { scrollEdgeEffectHidden(true, for: .top) } else { self }
    }
}
