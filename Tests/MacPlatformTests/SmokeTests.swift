import Testing
@testable import MacPlatform

@Test func versionIsDefined() {
    #expect(MacPlatformVersion.value == "0.1.0")
}
