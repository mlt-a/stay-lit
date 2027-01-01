import Foundation

/// Reads the sessions Codex keeps in `~/.codex`: a lock per open session and a journal of its
/// turns. Codex documents neither. Nothing is written there, and no lock is ever taken.
public struct CodexSessionReader: AgentSessionReading {
    private let directory: URL
    private let isLockHeld: @Sendable (URL) -> Bool

    /// How much of the end of a journal is read: a journal holds the whole conversation.
    private static let tailLength: UInt64 = 64 * 1024

    public init(
        directory: URL = FileManager.default.homeDirectoryForCurrentUser
            .appending(path: ".codex", directoryHint: .isDirectory),
        isLockHeld: @escaping @Sendable (URL) -> Bool = Self.isHeldByAProcess
    ) {
        self.directory = directory
        self.isLockHeld = isLockHeld
    }

    @concurrent public func sessions() async -> AgentSessionCounts {
        // A missing directory is not an error: Codex is not installed or never ran.
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory.appending(path: "thread-writer-locks", directoryHint: .isDirectory),
            includingPropertiesForKeys: nil
        ) else { return .none }

        // `<thread id>.lock` is a session, `.coordination.lock` is not. A lock left by a crash
        // is no longer held.
        let activities = files.compactMap { file -> AgentActivity? in
            let thread = file.deletingPathExtension().lastPathComponent
            guard file.pathExtension == "lock", UUID(uuidString: thread) != nil, isLockHeld(file)
            else { return nil }
            return activity(of: thread)
        }
        return AgentSessionCounts(activities)
    }

    /// Asks whether the lock could be taken, without taking it: holding it, even briefly, could
    /// get in the way of Codex.
    public static func isHeldByAProcess(_ file: URL) -> Bool {
        let descriptor = open(file.path(percentEncoded: false), O_RDONLY)
        guard descriptor >= 0 else { return false }
        defer { close(descriptor) }
        var lock = flock()
        lock.l_type = Int16(F_WRLCK)
        lock.l_whence = Int16(SEEK_SET)
        return fcntl(descriptor, F_GETLK, &lock) == 0 && lock.l_type != Int16(F_UNLCK)
    }

    /// What the last turn event of the journal says. The files do not show a session that waits
    /// for the user: it counts as working.
    private func activity(of thread: String) -> AgentActivity {
        // No journal yet: the session is open and got no message.
        guard let journal = journal(of: thread) else { return .idle }
        // A journal we cannot read may be in a turn: staying awake is the safe side.
        guard let (tail, isPartial) = try? tail(of: journal) else { return .working }

        // Lines are decoded rather than searched: a message may quote these words. The first
        // one may be cut, and the last one still being written: neither decodes.
        let decoder = JSONDecoder()
        for line in tail.split(separator: UInt8(ascii: "\n")).reversed() {
            guard let entry = try? decoder.decode(Entry.self, from: line), entry.type == "event_msg"
            else { continue }
            switch entry.payload?.type {
            case "task_started": return .working
            case "task_complete", "turn_aborted": return .idle
            default: continue
            }
        }
        // A turn longer than what was read hides its start.
        return isPartial ? .working : .idle
    }

    /// The thread id is a UUIDv7: its first 48 bits are the creation time in milliseconds, which
    /// names the day folder of the journal. The neighbouring days cover a time zone change.
    private func journal(of thread: String) -> URL? {
        guard let milliseconds = UInt64(thread.filter { $0 != "-" }.prefix(12), radix: 16) else { return nil }
        let created = Date(timeIntervalSince1970: Double(milliseconds) / 1000)
        let dayFolder = Date.VerbatimFormatStyle(
            format: "\(year: .padded(4))/\(month: .twoDigits)/\(day: .twoDigits)",
            timeZone: .current,
            calendar: Calendar(identifier: .gregorian)
        )
        for offset: TimeInterval in [0, -86_400, 86_400] {
            let folder = directory.appending(
                path: "sessions/\(created.addingTimeInterval(offset).formatted(dayFolder))",
                directoryHint: .isDirectory
            )
            let files = try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            if let journal = files?.first(where: { $0.lastPathComponent.hasSuffix("-\(thread).jsonl") }) {
                return journal
            }
        }
        return nil
    }

    /// The end of the journal, and whether some of it was left out.
    private func tail(of journal: URL) throws -> (Data, isPartial: Bool) {
        let handle = try FileHandle(forReadingFrom: journal)
        defer { try? handle.close() }
        let size = try handle.seekToEnd()
        let start = size > Self.tailLength ? size - Self.tailLength : 0
        try handle.seek(toOffset: start)
        return (try handle.readToEnd() ?? Data(), start > 0)
    }

    private struct Entry: Decodable {
        var type: String
        var payload: Payload?

        struct Payload: Decodable {
            var type: String?
        }
    }
}
