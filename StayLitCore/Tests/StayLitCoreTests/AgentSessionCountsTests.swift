import Testing
@testable import StayLitCore

struct AgentSessionCountsTests {
    @Test func noSessionHasNoCountAndIsIdle() {
        #expect(AgentSessionCounts.none == AgentSessionCounts(working: 0, waiting: 0))
        #expect(AgentSessionCounts.none.activity == .idle)
    }

    @Test func workingAndWaitingSessionsAreCounted() {
        let counts = AgentSessionCounts([.working, .idle, .waiting, .working, .idle, .idle])

        #expect(counts == AgentSessionCounts(working: 2, waiting: 1))
    }

    @Test(arguments: [
        ([AgentActivity](), AgentActivity.idle),
        ([.idle, .idle], .idle),
        ([.idle, .waiting], .waiting),
        ([.waiting, .idle, .waiting], .waiting),
        ([.idle, .waiting, .working], .working),
        ([.working, .idle], .working),
    ])
    func theMostActiveSessionWins(activities: [AgentActivity], expected: AgentActivity) {
        #expect(AgentSessionCounts(activities).activity == expected)
    }

    @Test(arguments: [
        (AgentSessionCounts.none, false, AgentSessionSummary.noneWorking(waiting: 0)),
        (.none, true, .noneWorking(waiting: 0)),
        (AgentSessionCounts(waiting: 2), false, .noneWorking(waiting: 2)),
        (AgentSessionCounts(waiting: 2), true, .noneWorking(waiting: 2)),
        (AgentSessionCounts(working: 3, waiting: 1), true, .keptAwake(working: 3, waiting: 1)),
        (AgentSessionCounts(working: 1), true, .keptAwake(working: 1, waiting: 0)),
        (AgentSessionCounts(working: 3, waiting: 1), false, .pausedOnClose(working: 3)),
        (AgentSessionCounts(working: 1), false, .pausedOnClose(working: 1)),
    ])
    func workingSessionsWarnOnlyWhileTheMacWouldSleep(
        counts: AgentSessionCounts,
        isSleepBlocked: Bool,
        expected: AgentSessionSummary
    ) {
        #expect(counts.summary(isSleepBlocked: isSleepBlocked) == expected)
    }
}
