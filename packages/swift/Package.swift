// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SpanUI",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [.library(name: "SpanUI", targets: ["SpanUI"])],
    targets: [
        .target(name: "SpanUI"),
        .testTarget(name: "SpanUITests", dependencies: ["SpanUI"])
    ]
)
