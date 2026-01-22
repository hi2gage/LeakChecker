// swift-tools-version: 6.0

import PackageDescription
import CompilerPluginSupport

let package = Package(
    name: "LeakChecker",
    platforms: [.macOS(.v15)],
    products: [
        .library(
            name: "LeakChecker",
            targets: ["LeakChecker"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/swiftlang/swift-syntax.git", from: "600.0.0"),
    ],
    targets: [
        .macro(
            name: "LeakCheckerMacros",
            dependencies: [
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
            ]
        ),
        .target(
            name: "LeakChecker",
            dependencies: ["LeakCheckerMacros"]
        ),
        .testTarget(
            name: "LeakCheckerTests",
            dependencies: ["LeakChecker"]
        ),
    ]
)
