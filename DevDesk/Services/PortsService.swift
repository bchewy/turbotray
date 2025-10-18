import Foundation

enum PortsService {
    static func listListening(watched: [Int]? = nil) async -> [ListeningPort] {
        guard let out = try? await Shell.run("lsof", args: ["-nP", "-iTCP", "-sTCP:LISTEN"]) else { return [] }
        var rows: [ListeningPort] = []
        var seenKeys: Set<String> = [] // de-duplicate IPv4/IPv6 or multiple address bindings for same pid+port
        var isHeader = true
        for raw in out.split(separator: "\n") {
            let line = String(raw)
            if isHeader { isHeader = false; continue }
            if line.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { continue }
            let parts = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
            guard parts.count >= 2 else { continue }
            let command = parts[0]
            let pid = Int(parts[1]) ?? -1

            // Find the token that actually contains host:port (IPv4/IPv6/* forms),
            // avoiding trailing tokens like "(LISTEN)" that lsof appends.
            if let token = parts.reversed().first(where: { extractPort(from: $0) != nil }),
               let port = extractPort(from: token) {
                if let watched, !watched.contains(port) { continue }
                let key = "\(command)#\(pid)#\(port)"
                if seenKeys.insert(key).inserted {
                    rows.append(ListeningPort(_key: key, pid: pid, command: command, port: port, proto: "tcp"))
                }
            }
        }
        return rows
    }

    static func extractPort(from nameField: String) -> Int? {
        guard let colon = nameField.lastIndex(of: ":") else { return nil }
        let after = nameField.index(after: colon)
        let digits = nameField[after...].prefix { $0.isNumber }
        return Int(digits)
    }
}


