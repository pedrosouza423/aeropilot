import Testing
@testable import AgentCore

struct DryRunActuatorTests {
    @Test func registraAsAcoesEDevolveOK() async throws {
        let a = DryRunActuator()
        let click = InputAction.click(button: .left, count: 1, at: PixelPoint(x: 10, y: 20), modifiers: [])
        #expect(try await a.perform(click, geometry: testGeometry) == "OK")
        #expect(try await a.perform(.type(text: "Olá"), geometry: testGeometry) == "OK")
        #expect(await a.recorded == [click, .type(text: "Olá")])
    }

    @Test func cursorVirtualSegueCliquesEMovimentos() async throws {
        let a = DryRunActuator()
        #expect(try await a.perform(.cursorPosition, geometry: testGeometry) == "[694, 434]") // centro inicial
        _ = try await a.perform(.mouseMove(to: PixelPoint(x: 100, y: 200)), geometry: testGeometry)
        #expect(try await a.perform(.cursorPosition, geometry: testGeometry) == "[100, 200]")
        _ = try await a.perform(.click(button: .right, count: 2, at: PixelPoint(x: 5, y: 6), modifiers: []), geometry: testGeometry)
        #expect(try await a.perform(.cursorPosition, geometry: testGeometry) == "[5, 6]")
        _ = try await a.perform(.click(button: .left, count: 1, at: nil, modifiers: []), geometry: testGeometry)
        #expect(try await a.perform(.cursorPosition, geometry: testGeometry) == "[5, 6]")
    }

    @Test func cancelarImpedeNovasAcoesAteResetar() async throws {
        let a = DryRunActuator()
        await a.cancelAll()
        await #expect(throws: CancellationError.self) {
            _ = try await a.perform(.wait(duration: 1), geometry: testGeometry)
        }
        #expect(await a.recorded.isEmpty)
        await a.resetCancellation()
        #expect(try await a.perform(.wait(duration: 1), geometry: testGeometry) == "OK")
    }
}
