import Foundation
import Testing
@testable import StayLitCore

/// One Codex session in a stand-in for `~/.codex`, which is never touched.
private final class CodexFolder {
    private let folder = TemporaryFolder()
    private var descriptors: [Int32] = []

    /// A UUIDv7: `0199a0000000` is its creation time in milliseconds.
    private let thread = "0199a000-0000-7000-8000-000000000001"
    private let created = Date(timeIntervalSince1970: Double(0x0199_a000_0000) / 1000)

    init() throws {
        try folder.create("thread-writer-locks")
    }

    deinit {
        descriptors.forEach { _ = close($0) }
    }

    /// The lock file, held with a real `flock` as Codex holds it, unless `held` is false.
    func lock(held: Bool = true) throws {
        let path = folder.url.appending(path: "thread-writer-locks/\(thread).lock").path(percentEncoded: false)
        let descriptor = open(path, O_CREAT | O_RDWR, 0o600)
        try #require(descriptor >= 0)
        descriptors.append(descriptor)
        if held { try #require(flock(descriptor, LOCK_EX | LOCK_NB) == 0) }
    }

    /// The journal, in the folder of the local day `daysLater` after the creation of the thread.
    @discardableResult
    func journal(_ lines: [String], daysLater: Int = 0) throws -> URL {
        let calendar = Calendar(identifier: .gregorian)
        let date = try #require(calendar.date(byAdding: .day, value: daysLater, to: created))
        let day = calendar.dateComponents([.year, .month, .day], from: date)
        let path = String(format: "sessions/%04d/%02d/%02d", day.year!, day.month!, day.day!)
        let file = "\(path)/rollout-2025-01-01T00-00-00-\(thread).jsonl"
        try folder.write(file, lines.map { $0 + "\n" }.joined())
        return folder.url.appending(path: file)
    }

    func sessions() async -> AgentSessionCounts {
        await CodexSessionReader(directory: folder.url).sessions()
    }
}

private func event(_ type: String) -> String {
    #"{"type":"event_msg","payload":{"type":"\#(type)"}}"#
}

private func message(_ text: String) -> String {
    #"{"type":"response_item","payload":{"type":"message","content":"\#(text)"}}"#
}

struct CodexSessionReaderTests {
    @Test func aTurnInProgressWorks() async throws {
        let folder = try CodexFolder()
        try folder.lock()
        try folder.journal([event("task_started"), message("hello")])

        #expect(await folder.sessions() == AgentSessionCounts(working: 1))
    }

    @Test func aLockNobodyHoldsIsNoSession() async throws {
        let folder = try CodexFolder()
        try folder.lock(held: false)
        try folder.journal([event("task_started")])

        #expect(await folder.sessions() == .none)
    }

    @Test(arguments: ["task_complete", "turn_aborted"])
    func anEndedTurnIsIdle(end: String) async throws {
        let folder = try CodexFolder()
        try folder.lock()
        try folder.journal([event("task_started"), event(end)])

        #expect(await folder.sessions() == .none)
    }

    @Test func aTurnLongerThanWhatIsReadWorks() async throws {
        let folder = try CodexFolder()
        try folder.lock()
        let long = message(String(repeating: "a", count: 150_000))
        try folder.journal([event("task_started"), long, long])

        #expect(await folder.sessions() == AgentSessionCounts(working: 1))
    }

    /// The line that ends a turn carries the whole last answer.
    @Test func aTurnEndedByALongAnswerIsIdle() async throws {
        let folder = try CodexFolder()
        try folder.lock()
        let answer = String(repeating: "a", count: 100_000)
        try folder.journal([
            event("task_started"),
            #"{"type":"event_msg","payload":{"type":"task_complete","last_agent_message":"\#(answer)"}}"#,
        ])

        #expect(await folder.sessions() == .none)
    }

    @Test func aJournalThatCannotBeReadWorks() async throws {
        let folder = try CodexFolder()
        try folder.lock()
        let journal = try folder.journal([event("task_complete")])
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: journal.path(percentEncoded: false))

        #expect(await folder.sessions() == AgentSessionCounts(working: 1))
    }

    @Test func aSessionWithoutMessageIsIdle() async throws {
        let folder = try CodexFolder()
        try folder.lock()
        #expect(await folder.sessions() == .none)

        // A journal read whole, without any turn.
        try folder.journal([#"{"type":"session_meta","payload":{}}"#])
        #expect(await folder.sessions() == .none)
    }

    @Test func anEventNamedInAMessageDoesNotCount() async throws {
        let folder = try CodexFolder()
        try folder.lock()
        try folder.journal([event("task_complete"), message(#"event_msg \"task_started\""#)])

        #expect(await folder.sessions() == .none)
    }

    @Test func aJournalFromTheDayBeforeIsFound() async throws {
        let folder = try CodexFolder()
        try folder.lock()
        try folder.journal([event("task_started")], daysLater: -1)

        #expect(await folder.sessions() == AgentSessionCounts(working: 1))
    }
}
