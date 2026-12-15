import SwiftUI

// Edit this file while `hotswift` runs; the app updates on every save.
// It is also part of the app target, so release builds use it directly.
struct HotRoot: View {
    @State private var count = 0

    var body: some View {
        VStack(spacing: 16) {
            Text("Hello from hot reload")
                .font(.largeTitle.bold())
            Text("Tapped \(count) times")
            Button("Tap me") { count += 1 }
                .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}
