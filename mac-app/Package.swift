// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Ria",
    platforms: [.macOS(.v26)],
    targets: [
        .target(name: "RiaKit"),
        .executableTarget(name: "Ria", dependencies: ["RiaKit"]),
        .testTarget(name: "RiaKitTests", dependencies: ["RiaKit"]),
        .testTarget(name: "RiaTests", dependencies: ["Ria", "RiaKit"]),
    ]
)
