import Foundation

enum ShellError: Error, CustomStringConvertible {
    case nonZeroExit(Int32, String)
    case failedToStart(String)

    var description: String {
        switch self {
        case let .nonZeroExit(code, out): return "exit(\(code)): \(out)"
        case let .failedToStart(msg): return msg
        }
    }
}

struct Shell {
    nonisolated(unsafe) static let defaultPATH = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"

    @discardableResult
    static func run(
        _ cmd: String,
        args: [String] = [],
        envPath: String = defaultPATH,
        timeout: TimeInterval = 8,
        extraEnv: [String: String] = [:]
    ) async throws -> String {
        let command = ([cmd] + args).joined(separator: " ")
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lc", command]
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = envPath + ":" + (env["PATH"] ?? "")
        for (k, v) in extraEnv { env[k] = v }
        process.environment = env

        let outPipe = Pipe()
        let errPipe = Pipe()
        process.standardOutput = outPipe
        process.standardError = errPipe

        do {
            try process.run()
        } catch {
            throw ShellError.failedToStart("Failed to start: \(command)")
        }

        let start = Date()
        while process.isRunning && Date().timeIntervalSince(start) < timeout {
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        if process.isRunning {
            process.terminate()
        }
        let outData = try outPipe.fileHandleForReading.readToEnd() ?? Data()
        let errData = try errPipe.fileHandleForReading.readToEnd() ?? Data()
        let out = String(decoding: outData, as: UTF8.self)
        let err = String(decoding: errData, as: UTF8.self)
        if process.terminationStatus != 0 {
            throw ShellError.nonZeroExit(process.terminationStatus, err.isEmpty ? out : err)
        }
        return out
    }
}


