import Foundation
import Testing
@testable import StayLitCore

/// Stands in for `~/.t3`, which is never touched.
private struct T3Folder {
    private let folder = TemporaryFolder()

    func writeRuntime(_ content: String) throws {
        try folder.write("userdata/server-runtime.json", content)
    }

    func reader(heldAwake: Set<Int32>) -> T3CodeReader {
        T3CodeReader(directory: folder.url, pidsHeldAwake: { heldAwake })
    }
}

struct T3CodeReaderTests {
    @Test func onlyAnAssertionForTheServerIsWork() async throws {
        let folder = T3Folder()
        try folder.writeRuntime(#"{"pid":100}"#)

        #expect(await folder.reader(heldAwake: [101]).sessions() == .none)
        #expect(await folder.reader(heldAwake: [100]).sessions() == AgentSessionCounts(hasUnlistedWork: true))
    }

    @Test(arguments: [nil, "not json", #"{"port":3773}"#] as [String?])
    func aMissingOrInvalidFileReadsAsNothing(content: String?) async throws {
        let folder = T3Folder()
        if let content { try folder.writeRuntime(content) }

        #expect(await folder.reader(heldAwake: [100]).sessions() == .none)
    }
}
