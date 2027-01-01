import Foundation
import IOKit.pwr_mgt

/// Tells whether an agent runs in T3 Code, which asks macOS to stay awake while one of its agents
/// works or waits. Its server runs `caffeinate` on its own behalf: T3 Code does not document this,
/// nor the file that holds the server pid.
public struct T3CodeReader: AgentSessionReading {
    private let directory: URL
    private let pidsHeldAwake: @Sendable () -> Set<Int32>

    public init(
        directory: URL = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: ".t3", directoryHint: .isDirectory),
        pidsHeldAwake: @escaping @Sendable () -> Set<Int32> = Self.pidsPreventingIdleSleep
    ) {
        self.directory = directory
        self.pidsHeldAwake = pidsHeldAwake
    }

    @concurrent public func sessions() async -> AgentSessionCounts {
        // A missing or unreadable file is not an error: T3 Code is not installed or never ran.
        guard let data = try? Data(contentsOf: directory.appending(path: "userdata/server-runtime.json")),
              let server = try? JSONDecoder().decode(Server.self, from: data),
              pidsHeldAwake().contains(server.pid)
        else { return .none }
        return AgentSessionCounts(hasUnlistedWork: true)
    }

    /// The processes on whose behalf an assertion prevents idle sleep. The pid that holds the
    /// assertion does not count: `coreaudiod` and `caffeinate` hold them for others.
    public static func pidsPreventingIdleSleep() -> Set<Int32> {
        var copied: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsByProcess(&copied) == kIOReturnSuccess,
              let byProcess = copied?.takeRetainedValue() as? [NSNumber: [[String: Any]]]
        else { return [] }
        // Not in the public IOKit headers, hence the literal.
        let onBehalfOfKey = "AssertionOnBehalfOfPID"
        return Set(byProcess.values.joined().compactMap { assertion in
            guard assertion[kIOPMAssertionTypeKey] as? String == kIOPMAssertionTypePreventUserIdleSystemSleep
            else { return nil }
            return (assertion[onBehalfOfKey] as? NSNumber)?.int32Value
        })
    }

    private struct Server: Decodable {
        var pid: Int32
    }
}
