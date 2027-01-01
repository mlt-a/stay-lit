import Foundation

/// A folder of its own for one test, removed afterwards. It exists once something is written in
/// it, or after `create`.
final class TemporaryFolder {
    let url = FileManager.default.temporaryDirectory
        .appending(path: "StayLit-\(UUID().uuidString)", directoryHint: .isDirectory)

    deinit {
        try? FileManager.default.removeItem(at: url)
    }

    /// Creates the folder at `path`, or this one.
    func create(_ path: String = "") throws {
        try FileManager.default.createDirectory(at: url.appending(path: path), withIntermediateDirectories: true)
    }

    /// Writes a file and creates the folders that lead to it.
    func write(_ path: String, _ content: String) throws {
        let file = url.appending(path: path)
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try content.write(to: file, atomically: true, encoding: .utf8)
    }
}
