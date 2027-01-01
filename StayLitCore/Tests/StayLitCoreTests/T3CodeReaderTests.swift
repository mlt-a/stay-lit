import Foundation
import Testing
@testable import StayLitCore

/// Writes into a folder of its own and removes it afterwards. Never touches the real `~/.t3`.
private final class T3Folder {
    let url = FileManager.default.temporaryDirectory
        .appending(path: "StayLitT3-\(UUID().uuidString)", directoryHint: .isDirectory)

    init() throws {
        try FileManager.default.createDirectory(
            at: url.appending(path: "userdata"),
            withIntermediateDirectories: true
        )
    }

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    func writeRuntime(_ content: String) throws {
        try content.write(to: url.appending(path: "userdata/server-runtime.json"), atomically: true, encoding: .utf8)
    }

    func reader(heldAwake: Set<Int32>) -> T3CodeReader {
        T3CodeReader(directory: url, pidsHeldAwake: { heldAwake })
    }
}

struct T3CodeReaderTests {
    @Test func onlyAnAssertionForTheServerIsWork() async throws {
        let folder = try T3Folder()
        try folder.writeRuntime(#"{"pid":100}"#)

        #expect(await folder.reader(heldAwake: [101]).sessions() == .none)
        #expect(await folder.reader(heldAwake: [100]).sessions() == AgentSessionCounts(hasUnlistedWork: true))
    }

    @Test(arguments: [nil, "not json", #"{"port":3773}"#] as [String?])
    func aMissingOrInvalidFileReadsAsNothing(content: String?) async throws {
        let folder = try T3Folder()
        if let content { try folder.writeRuntime(content) }

        #expect(await folder.reader(heldAwake: [100]).sessions() == .none)
    }
}
