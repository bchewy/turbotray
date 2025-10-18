import Foundation
import AppKit

enum EditorApp: String, CaseIterable, Identifiable {
    case code, cursor
    var id: String { rawValue }
    var displayName: String { self == .code ? "VS Code" : "Cursor" }
    var candidateAppNames: [String] {
        switch self {
        case .code:
            return ["Visual Studio Code", "Visual Studio Code - Insiders"]
        case .cursor:
            return ["Cursor"]
        }
    }
}

enum EditorService {
    static func open(path: String, editor: EditorApp) async {
        let escapedPath = escape(path)
        for name in editor.candidateAppNames {
            let escapedName = escape(name)
            if (try? await Shell.run("open", args: ["-a", "\"\(escapedName)\"", "\"\(escapedPath)\""], timeout: 6)) != nil {
                return
            }
        }
        // Fallback: open folder in Finder
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }

    private static func escape(_ s: String) -> String {
        return s.replacingOccurrences(of: "\"", with: "\\\"")
    }
}


