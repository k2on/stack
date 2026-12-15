import SwiftUI
import HotReload

@main
struct HotApp: App {
    var body: some Scene {
        WindowGroup {
            // Debug builds: replaced by each build hotswift pushes from your laptop.
            // Release builds: just HotRoot().
            HotReloadView { HotRoot() }
        }
    }
}
