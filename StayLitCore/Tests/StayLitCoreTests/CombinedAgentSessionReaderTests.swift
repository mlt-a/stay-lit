import Testing
@testable import StayLitCore

struct CombinedAgentSessionReaderTests {
    private func combined(_ counts: AgentSessionCounts...) async -> AgentSessionCounts {
        await CombinedAgentSessionReader(counts.map { FakeAgentSessionReader(counts: $0) }).sessions()
    }

    @Test func aWaitingSessionWithUnlistedWorkIsWorkingWithOneAmberLight() async {
        let sessions = await combined(
            AgentSessionCounts(waiting: 1),
            AgentSessionCounts(hasUnlistedWork: true)
        )

        #expect(sessions.activity == .working)
        #expect(LidLight.row(for: sessions) == [.waiting])
    }

    @Test(arguments: [0, 1])
    func unlistedWorkShowsOneGreenLight(workingSessions: Int) async {
        let sessions = await combined(
            AgentSessionCounts(working: workingSessions),
            AgentSessionCounts(hasUnlistedWork: true)
        )

        #expect(LidLight.row(for: sessions) == [.working])
    }
}
