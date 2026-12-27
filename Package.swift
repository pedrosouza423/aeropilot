// swift-tools-version: 6.0
import PackageDescription

// Nas Command Line Tools (sem Xcode), os testes rodam via `scripts/test.sh`
// (ver docs/dev-setup.md): ele passa as flags do Testing.framework pela linha de comando.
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
        .testTarget(name: "AgentCoreTests", dependencies: ["AgentCore"]),
        .testTarget(name: "AnthropicClientTests", dependencies: ["AnthropicClient", "AgentCore"]),
        .testTarget(name: "MacPlatformTests", dependencies: ["MacPlatform", "AgentCore"]),
    ],
    swiftLanguageModes: [.v6]
)
