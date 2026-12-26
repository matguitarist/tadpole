// swift-tools-version: 6.0
import PackageDescription

// BG3 file formats and mod logic, kept free of UI code so it can be tested
// on its own (`swift test` here, or ⌘U in Xcode).
let package = Package(
    name: "TadpoleCore",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "TadpoleCore", targets: ["TadpoleCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/matguitarist/ProcessKit", from: "0.5.0"),
        .package(url: "https://github.com/matguitarist/ArchiveKit", from: "0.4.1"),
        .package(url: "https://github.com/matguitarist/DownloadKit", from: "0.5.0"),
        .package(url: "https://github.com/matguitarist/NexusKit", from: "0.3.0"),
        .package(url: "https://github.com/matguitarist/SteamKit", from: "0.4.0"),
        .package(url: "https://github.com/matguitarist/LogKit", from: "0.8.1"),
    ],
    targets: [
        .target(name: "TadpoleCore", dependencies: [
            .product(name: "ProcessKit", package: "ProcessKit"),
            .product(name: "ArchiveKit", package: "ArchiveKit"),
            .product(name: "DownloadKit", package: "DownloadKit"),
            .product(name: "NexusKit", package: "NexusKit"),
            .product(name: "SteamKit", package: "SteamKit"),
            .product(name: "LogKit", package: "LogKit"),
        ]),
        .testTarget(name: "TadpoleCoreTests", dependencies: [
            "TadpoleCore",
            .product(name: "ProcessKit", package: "ProcessKit"),
            .product(name: "ArchiveKit", package: "ArchiveKit"),
            .product(name: "DownloadKit", package: "DownloadKit"),
            .product(name: "NexusKit", package: "NexusKit"),
            .product(name: "LogKit", package: "LogKit"),
        ]),
    ]
)
