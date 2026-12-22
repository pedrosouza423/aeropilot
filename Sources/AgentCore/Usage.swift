import Foundation

public struct UsageRecord: Equatable, Sendable, Codable {
    public var model: String
    public var inputTokens: Int
    /// Inclui thinking.
    public var outputTokens: Int
    public var cacheCreationInputTokens: Int
    public var cacheReadInputTokens: Int

    public init(model: String, inputTokens: Int, outputTokens: Int,
                cacheCreationInputTokens: Int = 0, cacheReadInputTokens: Int = 0) {
        self.model = model
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheCreationInputTokens = cacheCreationInputTokens
        self.cacheReadInputTokens = cacheReadInputTokens
    }
}

/// USD por milhão de tokens.
public struct ModelPrice: Equatable, Sendable, Codable {
    public var input: Decimal
    public var output: Decimal
    public var cacheRead: Decimal
    public var cacheWrite5m: Decimal
    /// Faixa de tokens de prompt em que o preço vale (ex.: Haiku 5.5 até 100k). nil = qualquer.
    public var tier: ClosedRange<Int>?

    public init(input: Decimal, output: Decimal, cacheRead: Decimal, cacheWrite5m: Decimal,
                tier: ClosedRange<Int>? = nil) {
        self.input = input
        self.output = output
        self.cacheRead = cacheRead
        self.cacheWrite5m = cacheWrite5m
        self.tier = tier
    }
}

public struct PriceTable: Equatable, Sendable, Codable {
    public var sourceURL: URL
    public var retrievedAt: Date
    public var prices: [String: [ModelPrice]]

    public init(sourceURL: URL, retrievedAt: Date, prices: [String: [ModelPrice]]) {
        self.sourceURL = sourceURL
        self.retrievedAt = retrievedAt
        self.prices = prices
    }

    /// Valores da spec 11 §2.1, consultados em 2026-12-22. Estimativa: o valor cobrado está no Console da Anthropic.
    public static let `default` = PriceTable(
        sourceURL: URL(string: "https://platform.claude.com/docs/en/about-claude/pricing.md")
            ?? URL(fileURLWithPath: "/"),
        retrievedAt: Date(timeIntervalSince1970: 1_797_897_600), // 2026-12-22T00:00:00Z
        prices: [
            "claude-sonnet-5-5": [ModelPrice(input: usd(200, -2), output: usd(1000, -2),
                                             cacheRead: usd(10, -2), cacheWrite5m: usd(250, -2))],
            "claude-opus-5-5": [ModelPrice(input: usd(400, -2), output: usd(2000, -2),
                                           cacheRead: usd(20, -2), cacheWrite5m: usd(500, -2))],
            "claude-haiku-5-5": [ModelPrice(input: usd(10, -2), output: usd(50, -2),
                                            cacheRead: usd(1, -2), cacheWrite5m: usd(125, -3),
                                            tier: 0...100_000)],
        ])
}

/// `mantissa × 10^exponent`, exato (sem passar por Double).
private func usd(_ mantissa: UInt64, _ exponent: Int) -> Decimal {
    Decimal(sign: .plus, exponent: exponent, significand: Decimal(mantissa))
}

/// Nunca 0 por falta de preço.
public enum CostEstimate: Equatable, Sendable {
    case usd(Decimal)
    case unknown
}

public struct UsageSnapshot: Equatable, Sendable {
    public var task: UsageRecord
    public var cost: CostEstimate
    public var steps: Int
    public var duration: Double

    public init(task: UsageRecord, cost: CostEstimate, steps: Int, duration: Double) {
        self.task = task
        self.cost = cost
        self.steps = steps
        self.duration = duration
    }
}
