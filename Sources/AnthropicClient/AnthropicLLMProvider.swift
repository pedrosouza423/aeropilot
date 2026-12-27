import AgentCore
import Foundation

/// Adaptador Anthropic da porta `LLMProviding`. Único lugar que junta wire types e tipos neutros.
public struct AnthropicLLMProvider: LLMProviding {
    public let descriptor: ProviderDescriptor
    private let client: AnthropicHTTPClient
    private let keys: any APIKeyProviding

    public init(client: AnthropicHTTPClient, keys: any APIKeyProviding, model: String = "claude-sonnet-5-5") {
        self.client = client
        self.keys = keys
        self.descriptor = ProviderDescriptor(id: .anthropic, model: model, supportsSingleActionPerTurn: true)
    }

    public func send(_ request: AgentRequest) async throws -> AgentResponse {
        guard let key = try keys.apiKey(), !key.isEmpty else { throw AnthropicError.missingAPIKey }
        let wire = try RequestBuilder.build(request)
        let response = try await client.send(wire, apiKey: key)
        return try ResponseTranslator.translate(response, requestedModel: request.model)
    }
}
