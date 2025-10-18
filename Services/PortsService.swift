import Foundation

enum PortsService {
    static func listListening() async -> [ListeningPort] {
        guard let out = try? await Shell.run("lsof", args: ["-nP", "-iTCP", "-sTCP:LISTEN"]) else { return [] }
        var rows: [ListeningPort] = []
        var isHeader = true
        for raw in out.split(separator: "\n") {
            let line = String(raw)
            if isHeader { isHeader = false; continue }
            if line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
            // Columns are space-separated, but fields can compress; use regex-ish tokenization by whitespace
            let parts = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
            guard parts.count >= 2 else { continue }
            let command = parts[0]
            guard let pid = Int(parts[1]) else { continue }
            // NAME field is usually the last token before "(LISTEN)"; find the last token that looks like host:port
            if let token = parts.reversed().first(where: { $0.contains(":") }),
               let port = extractPort(from: token) {
                let key = "\(command)#\(pid)#\(port)"
                rows.append(ListeningPort(_key: key, pid: pid, command: command, port: port, proto: "tcp"))
            } else {
                #if DEBUG
                print("[PortsService] Could not parse port from line: \(line)")
                #endif
            }
        }
        return rows
    }

    static func extractPort(from nameField: String) -> Int? {
        // Examples: "*:3000 (LISTEN)", "127.0.0.1:5432 (LISTEN)", "[::1]:8000 (LISTEN)"
        guard let colon = nameField.lastIndex(of: ":") else { return nil }
        let after = nameField.index(after: colon)
        let digits = nameField[after...].prefix { $0.isNumber }
        return Int(digits)
    }
}


