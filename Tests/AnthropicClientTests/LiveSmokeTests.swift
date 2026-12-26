import AgentCore
import Foundation
import Testing
@testable import AnthropicClient

/// Chamada REAL à API. Desligado por padrão (gasta centavos). Para rodar:
///   AEROPILOT_LIVE_TEST=1 ANTHROPIC_API_KEY=... scripts/test.sh --filter LiveSmokeTests
/// Nunca imprime a chave; só o `usage` da resposta.
struct LiveSmokeTests {
    static let enabled = ProcessInfo.processInfo.environment["AEROPILOT_LIVE_TEST"] == "1"

    /// PNG cinza 64×64.
    static let png64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAIAAAAlC+aJAAAAwElEQVR4nNXOQREAAAyDMKRX+kTw4BYFYc9RByzqgEUdsKgDFnXAog5Y1AGLOmBRByzqgEUdsKgDFnXAog5Y1AGLOmBRByzqgEUdsKgDFnXAog5Y1AGLOmBRByzqgEUdsKgDFnXAog5Y1AGLOmBRByzqgEUdsKgDFnXAog5Y1AGLOmBRByzqgEUdsKgDFnXAog5Y1AGLOmBRByzqgEUdsKgDFnXAog5Y1AGLOmBRByzqgEUdsKgDFnXAog5Y1AHrAB8+AWlViFU0AAAAAElFTkSuQmCC"

    @Test(.enabled(if: LiveSmokeTests.enabled))
    func requisicaoMinimaComToolsetEImagem() async throws {
        let key = try #require(ProcessInfo.processInfo.environment["ANTHROPIC_API_KEY"], "defina ANTHROPIC_API_KEY")
        let provider = AnthropicLLMProvider(client: AnthropicHTTPClient(), keys: FakeKeys(key: key))
        let request = AgentRequest(
            system: "Você é um agente que opera um Mac. Responda em uma frase.",
            messages: [ConversationMessage(role: .user, blocks: [
                .text("Descreva a imagem em poucas palavras."),
                .image(ImageData(data: Data(base64Encoded: Self.png64) ?? Data(), mediaType: "image/png")),
            ])],
            model: "claude-sonnet-5-5", effort: "medium", maxTokens: 1024, singleActionPerTurn: true)
        let response = try await provider.send(request)
        let usage = try #require(response.usage)
        print("LIVE usage: input=\(usage.inputTokens) output=\(usage.outputTokens) cacheWrite=\(usage.cacheCreationInputTokens) cacheRead=\(usage.cacheReadInputTokens) stop=\(response.stop)")
        #expect(usage.inputTokens + usage.cacheCreationInputTokens + usage.cacheReadInputTokens > 0)
    }
}
