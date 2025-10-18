import Foundation

enum ActiveFolderService {
    static func frontmostFinderFolder() async -> URL? {
        // Use AppleScript via osascript to get the Finder insertion location.
        // Falls back to nil if Finder not permitted or no window is frontmost.
        let script = "'tell application \"Finder\" to get POSIX path of (insertion location as alias)'"
        guard let out = try? await Shell.run("osascript", args: ["-e", script]) else { return nil }
        let path = out.trimmingCharacters(in: .whitespacesAndNewlines)
        guard path.isEmpty == false else { return nil }
        let url = URL(fileURLWithPath: path)
        return FileManager.default.fileExists(atPath: url.path, isDirectory: nil) ? url : nil
    }

    static var homeDirectory: URL { FileManager.default.homeDirectoryForCurrentUser }
}


