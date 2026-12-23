// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "HafeziQuranReader",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "HafeziQuranReader", targets: ["HafeziQuranReader"])
    ],
    targets: [
        .executableTarget(
            name: "HafeziQuranReader",
            path: "Sources/HafeziQuranReader"
        )
    ]
)
