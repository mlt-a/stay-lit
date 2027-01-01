@testable import StayLitCore

/// Sessions the test sets by hand. `value` stands for one session in that state, which is all
/// the guard tests need.
final class FakeAgentSessionReader: AgentSessionReading, Sendable {
    private let current: LockedValue<AgentSessionCounts>

    init(_ activity: AgentActivity = .idle) {
        current = LockedValue(AgentSessionCounts([activity]))
    }

    init(counts: AgentSessionCounts) {
        current = LockedValue(counts)
    }

    var value: AgentActivity {
        get { current.value.activity }
        set { current.value = AgentSessionCounts([newValue]) }
    }

    var counts: AgentSessionCounts {
        get { current.value }
        set { current.value = newValue }
    }

    func sessions() async -> AgentSessionCounts { counts }
}
