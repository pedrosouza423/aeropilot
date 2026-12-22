import AgentCore
import Foundation

/// Ferramentas próprias, exatamente como na spec 04 ("Ferramentas próprias").
public enum ToolSchemas {
    public static let askUserName = "ask_user"
    public static let openApplicationName = "open_application"

    public static let askUser = ToolDefinition.custom(
        name: askUserName,
        description: "Faz uma pergunta ao usuário e espera a resposta. Use para esclarecer pedidos ambíguos e para pedir confirmação antes de ações consequentes ou difíceis de desfazer (enviar, comprar, apagar, publicar, aceitar termos, alterar configurações do sistema). A resposta chega como texto; se o usuário não responder ou negar, isso será informado.",
        inputSchema: .object([
            "type": .string("object"),
            "properties": .object([
                "question": .object([
                    "type": .string("string"),
                    "description": .string("Pergunta curta e objetiva, em português."),
                ]),
                "kind": .object([
                    "type": .string("string"),
                    "enum": .array([.string("clarification"), .string("confirmation")]),
                ]),
                "details": .object([
                    "type": .array([.string("string"), .string("null")]),
                    "description": .string("Contexto adicional, por exemplo exatamente o que será enviado ou apagado."),
                ]),
            ]),
            "required": .array([.string("question"), .string("kind"), .string("details")]),
            "additionalProperties": .bool(false),
        ]),
        strict: true)

    public static let openApplication = ToolDefinition.custom(
        name: openApplicationName,
        description: "Abre (ou traz para frente) um aplicativo do Mac pelo nome, por exemplo \"TextEdit\", \"Safari\", \"Notas\". Mais rápido e confiável que clicar no Dock ou usar o Spotlight.",
        inputSchema: .object([
            "type": .string("object"),
            "properties": .object([
                "name": .object([
                    "type": .string("string"),
                    "description": .string("Nome do aplicativo como aparece no Finder."),
                ]),
            ]),
            "required": .array([.string("name")]),
            "additionalProperties": .bool(false),
        ]),
        strict: true)

    /// Ordem fixa e estável: toolset, `ask_user`, `open_application`.
    public static func tools(cacheToolset: Bool = true) -> [ToolDefinition] {
        [.computerToolset(configs: nil, cacheControl: cacheToolset ? .ephemeral : nil), askUser, openApplication]
    }
}
