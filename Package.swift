// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "SwiftTumbler",
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
        .visionOS(.v26),
    ],
    products: [
        .library(name: "SwiftTumbler", targets: ["SwiftTumbler"]),
        .library(name: "SwiftTumblerBox2D", targets: ["SwiftTumblerBox2D"]),
        .library(name: "SwiftTumblerSpriteKit", targets: ["SwiftTumblerSpriteKit"]),
    ],
    targets: [
        // The Tumbler protocol and its value types: bodies, impacts and tuning. Swift only, no
        // engine.
        .target(
            name: "SwiftTumbler"
        ),
        .testTarget(
            name: "SwiftTumblerTests",
            dependencies: ["SwiftTumbler"]
        ),

        // Box2D 2.0 (Erin Catto, zlib license: Box2D/License.txt), with a plain C++ facade
        // (TumblerWorld) that Swift calls directly.
        .target(
            name: "CBox2Dv2",
            exclude: ["Box2D/Source/Makefile", "Box2D/License.txt", "Box2D/Readme.txt"]
        ),
        // A Tumbler on Box2D, through C++ interoperability. Interoperability is viral: every Swift
        // module that imports this one must turn it on too.
        .target(
            name: "SwiftTumblerBox2D",
            dependencies: ["SwiftTumbler", "CBox2Dv2"],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),
        .testTarget(
            name: "SwiftTumblerBox2DTests",
            dependencies: ["SwiftTumblerBox2D"],
            swiftSettings: [.interoperabilityMode(.Cxx)]
        ),

        // A Tumbler on SpriteKit's physics. Swift only: no C++ interoperability needed.
        .target(
            name: "SwiftTumblerSpriteKit",
            dependencies: ["SwiftTumbler"]
        ),
    ],
    swiftLanguageModes: [.v6],
    cxxLanguageStandard: .cxx17
)
