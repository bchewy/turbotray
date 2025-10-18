import Foundation

enum GitService {
    static func status(at folder: URL) async -> GitInfo? {
        let path = folder.path
        guard let root = try? await Shell.run("git", args: ["-C", escape(path), "rev-parse", "--show-toplevel"]).trimmingCharacters(in: .whitespacesAndNewlines), !root.isEmpty else { return nil }
        let branch = (try? await Shell.run("git", args: ["-C", escape(path), "rev-parse", "--abbrev-ref", "HEAD"]).trimmingCharacters(in: .whitespacesAndNewlines)) ?? ""
        let statusOut = (try? await Shell.run("git", args: ["-C", escape(path), "status", "--porcelain"])) ?? ""
        let repoName = URL(fileURLWithPath: root).lastPathComponent
        let dirty = statusOut.split(separator: "\n").isEmpty == false

        // Ahead/behind relative to upstream if configured
        var ahead = 0
        var behind = 0
        if let upstream = try? await Shell.run("git", args: ["-C", escape(path), "rev-parse", "--abbrev-ref", "--symbolic-full-name", "@{u}"]).trimmingCharacters(in: .whitespacesAndNewlines), upstream.isEmpty == false {
            if let counts = try? await Shell.run("git", args: ["-C", escape(path), "rev-list", "--left-right", "--count", "HEAD...@{u}"]).trimmingCharacters(in: .whitespacesAndNewlines) {
                let parts = counts.split(whereSeparator: { $0 == "\t" || $0 == " " })
                if parts.count >= 2 {
                    // Format: "<ahead>\t<behind>"
                    ahead = Int(parts[0]) ?? 0
                    behind = Int(parts[1]) ?? 0
                }
            }
        }

        // Parse porcelain for change counts
        var stagedCount = 0
        var unstagedCount = 0
        var untrackedCount = 0
        for line in statusOut.split(separator: "\n") {
            if line.hasPrefix("??") { untrackedCount += 1; continue }
            guard line.count >= 2 else { continue }
            let x = line[line.startIndex]
            let y = line[line.index(after: line.startIndex)]
            if x != " " && x != "?" { stagedCount += 1 }
            if y != " " { unstagedCount += 1 }
        }

        return GitInfo(
            repoName: repoName,
            branch: branch,
            rootPath: root,
            dirty: dirty,
            ahead: ahead,
            behind: behind,
            stagedCount: stagedCount,
            unstagedCount: unstagedCount,
            untrackedCount: untrackedCount
        )
    }

    private static func escape(_ s: String) -> String { "\"\(s.replacingOccurrences(of: "\"", with: "\\\""))\"" }
}


