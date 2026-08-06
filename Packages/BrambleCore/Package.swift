// swift-tools-version: 6.0
import PackageDescription

// BrambleCore is deliberately free of SwiftUI and SwiftData so it builds and
// tests on macOS from the command line, with no iOS simulator runtime present.
let package = Package(
    name: "BrambleCore",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [
        .library(name: "BrambleCore", targets: ["BrambleCore"])
    ],
    targets: [
        .target(name: "BrambleCore"),
        .testTarget(name: "BrambleCoreTests", dependencies: ["BrambleCore"])
    ]
)
