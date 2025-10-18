import Foundation

enum GitService {
    static func status(at folder: URL) async -> GitInfo? {
        let path = folder.path
        guard let root = try? await Shell.run("git", args: ["-C", escape(path), "rev-parse", "--show-toplevel"]).trimmingCharacters(in: .whitespacesAndNewlines), !root.isEmpty else { return nil }
        let branch = (try? await Shell.run("git", args: ["-C", escape(path), "rev-parse", "--abbrev-ref", "HEAD"]).trimmingCharacters(in: .whitespacesAndNewlines)) ?? ""
        let dirtyOut = (try? await Shell.run("git", args: ["-C", escape(path), "status", "--porcelain"])) ?? ""
        let repoName = URL(fileURLWithPath: root).lastPathComponent
        let dirty = dirtyOut.split(separator: "\n").isEmpty == false
        return GitInfo(repoName: repoName, branch: branch, rootPath: root, dirty: dirty)
    }

    private static func escape(_ s: String) -> String { "\"\(s.replacingOccurrences(of: "\"", with: "\\\""))\"" }
}


