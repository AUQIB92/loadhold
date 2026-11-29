// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Loadhold",
    platforms: [.macOS("26.0")],
    products: [.executable(name: "Loadhold", targets: ["Loadhold"])],
    targets: [
        .executableTarget(
            name: "Loadhold",
            path: "Sources/Loadhold",
            swiftSettings: [.swiftLanguageMode(.v5)]
        )
    ]
)
