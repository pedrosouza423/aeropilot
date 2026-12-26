import Foundation

// Versão reduzida da F0 (spec 03). Fora desta etapa: `awaitingConfirmation(ConfirmationRequest)` e
// o detalhamento de `ActionRecord`/`TaskSummary`, que entram com o loop e os balões (F0.5).

public enum RunPhase: Equatable, Sendable { case thinking, acting }

public enum PauseReason: Equatable, Sendable {
    case userTakeover
    case blockedApp(name: String)
}

public enum LimitKind: Equatable, Sendable { case steps, duration, outputTokens, costCap }

public enum CompletionReason: Equatable, Sendable {
    case endTurn
    case limit(LimitKind)
}

public enum AgentFailure: Equatable, Sendable {
    case refusal(category: String?)
    case api(message: String)
    case permission(String)
    case `internal`(String)
}

public enum AgentState: Equatable, Sendable {
    case idle
    case running(RunPhase)
    case awaitingUser(question: String)
    case paused(reason: PauseReason)
    case completed(summary: String, reason: CompletionReason)
    case failed(AgentFailure)
    case cancelled
}

public struct ActionRecord: Equatable, Sendable {
    public var description: String
    public var result: String
    public init(description: String, result: String) { self.description = description; self.result = result }
}

public struct TaskSummary: Equatable, Sendable {
    public var state: AgentState
    public var steps: Int
    public var duration: Double
    public init(state: AgentState, steps: Int, duration: Double) {
        self.state = state
        self.steps = steps
        self.duration = duration
    }
}

public enum AgentEvent: Equatable, Sendable {
    case stateChanged(AgentState)
    /// SÓ blocos `text` do modelo; nunca conteúdo de thinking.
    case progress(String)
    case action(ActionRecord)
    case usage(UsageSnapshot)
    case finished(TaskSummary)
}
