import Testing
@testable import StayLitCore

struct AgentActivityTests {
    @Test(arguments: [
        ("busy" as String?, AgentActivity.working),
        ("shell", .working),
        ("idle", .idle),
        ("waiting", .waiting),
        ("compacting", .working),
        (nil, .working),
    ])
    func eachStatusMapsToAnActivity(status: String?, activity: AgentActivity) {
        #expect(AgentActivity(status: status) == activity)
    }

    @Test(arguments: ["idle", "waiting", "busy", nil] as [String?])
    func aSessionUnderRemoteControlWorks(status: String?) {
        #expect(AgentActivity(status: status, bridgeSessionId: "session_01abc") == .working)
    }

    @Test func anEmptyBridgeIsNotRemoteControl() {
        #expect(AgentActivity(status: "idle", bridgeSessionId: "") == .idle)
    }
}
