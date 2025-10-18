import Foundation

enum ProcessService {
    static func aggregateRuntimes() async -> [ProcessUsage] {
        // Limit to current user processes to avoid privileged queries that trigger task_for_pid errors in logs.
        guard let out = try? await Shell.run("/bin/zsh", args: ["-lc", "ps -x -o pid,comm,%cpu,%mem"]) else { return [] }
        var rows: [PIDUsageRow] = []
        var isHeader = true
        for raw in out.split(separator: "\n") {
            let line = String(raw).trimmingCharacters(in: .whitespaces)
            if isHeader { isHeader = false; continue }
            if line.isEmpty { continue }
            let parts = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
            guard parts.count >= 4, let pid = Int(parts[0]), let cpu = Double(parts[2]), let mem = Double(parts[3]) else { continue }
            let command = parts[1].lowercased()
            guard let name = runtimeName(for: command) else { continue }
            rows.append(PIDUsageRow(name: name, usage: PIDUsage(pid: pid, cpu: cpu, mem: mem)))
        }
        var agg: [String: [PIDUsage]] = [:]
        for r in rows { agg[r.name, default: []].append(r.usage) }
        var usages: [ProcessUsage] = []
        for (name, ps) in agg {
            let totalCPU = ps.reduce(0) { $0 + $1.cpu }
            let totalMem = ps.reduce(0) { $0 + $1.mem }
            usages.append(ProcessUsage(name: name, totalCPU: totalCPU, totalMem: totalMem, processes: ps))
        }
        return usages.sorted { $0.totalCPU > $1.totalCPU }
    }

    private struct PIDUsageRow { let name: String; let usage: PIDUsage }

    private static func runtimeName(for cmd: String) -> String? {
        if cmd.hasPrefix("node") { return "node" }
        if cmd.hasPrefix("python3") || cmd == "python" { return "python" }
        if cmd == "deno" { return "deno" }
        if cmd == "ruby" { return "ruby" }
        if cmd == "java" { return "java" }
        if cmd == "postgres" || cmd == "postmaster" { return "postgres" }
        return nil
    }

    static func kill(pid: Int, signal: Int = 9) async throws {
        _ = try await Shell.run("kill", args: ["-\(signal)", "\(pid)"])
    }

    static func killAll(pids: [Int], signal: Int = 9) async {
        for pid in pids {
            _ = try? await kill(pid: pid, signal: signal)
        }
    }
}


