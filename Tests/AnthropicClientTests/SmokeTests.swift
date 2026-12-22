import Testing
@testable import AnthropicClient

@Test func versionIsDefined() {
    #expect(AnthropicClientVersion.value == "0.1.0")
}
