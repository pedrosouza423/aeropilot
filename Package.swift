// swift-tools-version: 6.0
import PackageDescription

// As Command Line Tools trazem o Testing.framework fora do caminho padrão do SwiftPM
// (e não trazem XCTest). Ver docs/dev-setup.md e docs/specs/CHANGELOG.md.
let cltFrameworks = "/Library/Developer/CommandLineTools/Library/Developer/Frameworks"
let cltLibs = "/Library/Developer/CommandLineTools/Library/Developer/usr/lib"
let testSwift: [SwiftSetting] = [.unsafeFlags(["-F", cltFrameworks])]
let testLink: [LinkerSetting] = [.unsafeFlags(["-F", cltFrameworks, "-Xlinker", "-rpath", "-Xlinker", cltFrameworks, "-Xlinker", "-rpath", "-Xlinker", cltLibs])]

let package = Package(
    name: "AeroPilot",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "AeroPilot", targets: ["AeroPilotApp"]),
    ],
    targets: [
        .target(name: "AgentCore"),
        .target(name: "AnthropicClient", dependencies: ["AgentCore"]),
        .target(name: "MacPlatform", dependencies: ["AgentCore"]),
        .target(name: "VoiceInput"),
        .executableTarget(
            name: "AeroPilotApp",
            dependencies: ["AgentCore", "AnthropicClient", "MacPlatform", "VoiceInput"]
        ),
        .testTarget(name: "AgentCoreTests", dependencies: ["AgentCore"], swiftSettings: testSwift, linkerSettings: testLink),
        .testTarget(name: "AnthropicClientTests", dependencies: ["AnthropicClient"], swiftSettings: testSwift, linkerSettings: testLink),
        .testTarget(name: "MacPlatformTests", dependencies: ["MacPlatform"], swiftSettings: testSwift, linkerSettings: testLink),
    ],
    swiftLanguageModes: [.v6]
)
