/// What an agent session is doing.
public enum AgentActivity: Sendable, Equatable {
    /// Busy, or driven through Claude Code's Remote Control.
    case working
    /// Blocked on a permission or a question.
    case waiting
    /// Back to the prompt.
    case idle
}
