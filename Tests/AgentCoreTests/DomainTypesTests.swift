import Foundation
import Testing
@testable import AgentCore

struct DomainTypesTests {
    @Test func jsonValueIdaEVolta() throws {
        let v: JSONValue = .object([
            "a": .array([.number(1), .number(2.5), .null, .bool(true)]),
            "s": .string("açaí \"x\"/y\n"), "o": .object([:]),
        ])
        let data = try JSONEncoder().encode(v)
        #expect(try JSONDecoder().decode(JSONValue.self, from: data) == v)
    }

    @Test func jsonValueDecodificaBoolSemVirarNumero() throws {
        let v = try JSONDecoder().decode(JSONValue.self, from: Data("[true, 1, \"1\"]".utf8))
        #expect(v == .array([.bool(true), .number(1), .string("1")]))
    }

    @Test func usageRecordCodable() throws {
        let u = UsageRecord(model: "claude-sonnet-5-5", inputTokens: 6311, outputTokens: 318,
                            cacheCreationInputTokens: 5120, cacheReadInputTokens: 7)
        #expect(try JSONDecoder().decode(UsageRecord.self, from: JSONEncoder().encode(u)) == u)
    }

    @Test func precosPadraoDaSpec11() throws {
        let t = PriceTable.default
        let sonnet = try #require(t.prices["claude-sonnet-5-5"]?.first)
        #expect(sonnet.input == Decimal(string: "2.00")!)
        #expect(sonnet.output == Decimal(string: "10.00")!)
        #expect(sonnet.cacheRead == Decimal(string: "0.10")!)
        #expect(sonnet.cacheWrite5m == Decimal(string: "2.50")!)
        let opus = try #require(t.prices["claude-opus-5-5"]?.first)
        #expect(opus.input == Decimal(string: "4.00")!)
        #expect(opus.output == Decimal(string: "20.00")!)
        #expect(opus.cacheRead == Decimal(string: "0.20")!)
        #expect(opus.cacheWrite5m == Decimal(string: "5.00")!)
        let haiku = try #require(t.prices["claude-haiku-5-5"]?.first)
        #expect(haiku.input == Decimal(string: "0.10")!)
        #expect(haiku.output == Decimal(string: "0.50")!)
        #expect(haiku.cacheRead == Decimal(string: "0.01")!)
        #expect(haiku.cacheWrite5m == Decimal(string: "0.125")!)
        #expect(haiku.tier == 0...100_000)
    }

    @Test func tabelaDePrecosTemFonteEData() {
        let t = PriceTable.default
        #expect(t.sourceURL.absoluteString == "https://platform.claude.com/docs/en/about-claude/pricing.md")
        let iso = ISO8601DateFormatter().date(from: "2026-12-22T00:00:00Z")
        #expect(t.retrievedAt == iso)
    }

    @Test func tabelaDePrecosIdaEVoltaPreservaQuatroCasas() throws {
        let t = PriceTable.default
        let back = try JSONDecoder().decode(PriceTable.self, from: JSONEncoder().encode(t))
        #expect(back == t)
        let p = ModelPrice(input: Decimal(string: "0.0125")!, output: 1, cacheRead: 1, cacheWrite5m: 1)
        let pBack = try JSONDecoder().decode(ModelPrice.self, from: JSONEncoder().encode(p))
        #expect(pBack.input == Decimal(string: "0.0125")!)
    }

    @Test func igualdadeDeInputAction() {
        let a = InputAction.click(button: .left, count: 1, at: PixelPoint(x: 1, y: 2), modifiers: [.shift])
        #expect(a == .click(button: .left, count: 1, at: PixelPoint(x: 1, y: 2), modifiers: [.shift]))
        #expect(a != .click(button: .right, count: 1, at: PixelPoint(x: 1, y: 2), modifiers: [.shift]))
        #expect(InputAction.type(text: "a") != .type(text: "b"))
    }
}
