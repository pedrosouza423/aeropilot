import Testing
@testable import AgentCore

@Test func versionIsDefined() {
    #expect(AgentCoreVersion.value == "0.1.0")
}
