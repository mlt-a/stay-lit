/// Adds up what several readers see, one per tool.
public struct CombinedAgentSessionReader: AgentSessionReading {
    private let readers: [any AgentSessionReading]

    public init(_ readers: [any AgentSessionReading]) {
        self.readers = readers
    }

    @concurrent public func sessions() async -> AgentSessionCounts {
        var total = await withTaskGroup(of: AgentSessionCounts.self) { group in
            for reader in readers {
                group.addTask { await reader.sessions() }
            }
            return await group.reduce(into: AgentSessionCounts.none) { total, counts in
                total.working += counts.working
                total.waiting += counts.waiting
                total.hasUnlistedWork = total.hasUnlistedWork || counts.hasUnlistedWork
            }
        }
        // Work no session accounts for still gets one light. Any counted session may be that
        // work, so it adds none then.
        if total.hasUnlistedWork, total.working == 0, total.waiting == 0 {
            total.working = 1
        }
        return total
    }
}
