// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "HotReload",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "HotReload", targets: ["HotReload"])],
    targets: [
        .target(
            name: "HotReload",
            swiftSettings: [.define("DEBUG", .when(configuration: .debug))]
        )
    ]
)
