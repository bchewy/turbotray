import Foundation

enum DockerService {
    private static func extraDockerEnv() -> [String: String] {
        let env = ProcessInfo.processInfo.environment
        var extraEnv: [String: String] = [:]
        if env["DOCKER_HOST"] == nil {
            if FileManager.default.fileExists(atPath: "/var/run/docker.sock") {
                extraEnv["DOCKER_HOST"] = "unix:///var/run/docker.sock"
            } else {
                let colimaSock = (FileManager.default.homeDirectoryForCurrentUser.path as NSString).appendingPathComponent(".colima/default/docker.sock")
                if FileManager.default.fileExists(atPath: colimaSock) {
                    extraEnv["DOCKER_HOST"] = "unix://\(colimaSock)"
                }
            }
        }
        return extraEnv
    }

    static func isAvailable() async -> (ok: Bool, message: String) {
        do {
            let ver = try await Shell.run("docker", args: ["version"], timeout: 5, extraEnv: extraDockerEnv())
            return (true, ver.split(separator: "\n").first.map(String.init) ?? "docker available")
        } catch {
            return (false, String(describing: error))
        }
    }
    private struct DockerLine: Decodable {
        let ID: String?
        let Image: String?
        let Status: String?
        let Names: String?
        let State: String?
    }

    static func listContainers() async -> [DockerContainer] {
        // Prefer DOCKER_HOST if provided; else default to common unix sockets (Docker Desktop, Colima).
        let extraEnv = extraDockerEnv()
        // Attempt JSON lines format first
        do {
            let out = try await Shell.run("docker", args: ["ps", "-a", "--format", "'{{json .}}'"], extraEnv: extraEnv)
            var results: [DockerContainer] = []
            let decoder = JSONDecoder()
            for line in out.split(separator: "\n") {
                guard let data = String(line).data(using: .utf8) else { continue }
                if let row = try? decoder.decode(DockerLine.self, from: data) {
                    let id = row.ID ?? ""
                    let image = row.Image ?? ""
                    let status = row.Status ?? ""
                    let names = row.Names ?? id
                    let state = row.State ?? ""
                    results.append(DockerContainer(_id: id, image: image, status: status, names: names, state: state))
                }
            }
            if !results.isEmpty { return results }
        } catch {
            // fallthrough to plain parser
        }

        // Fallback to plain delimited format to bypass any shell quoting oddities
        let fmt = "'{{.ID}}|{{.Names}}|{{.Image}}|{{.State}}|{{.Status}}'"
        guard let out2 = try? await Shell.run("docker", args: ["ps", "-a", "--format", fmt], extraEnv: extraEnv) else { return [] }
        var rows: [DockerContainer] = []
        for raw in out2.split(separator: "\n") {
            let parts = String(raw).split(separator: "|", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 5 else { continue }
            rows.append(DockerContainer(_id: parts[0], image: parts[2], status: parts[4], names: parts[1], state: parts[3]))
        }
        return rows
    }

    static func kill(id: String) async throws {
        _ = try await Shell.run("docker", args: ["kill", id], extraEnv: extraDockerEnv())
    }

    static func remove(id: String, force: Bool = true) async throws {
        var args = ["rm"]
        if force { args.append("-f") }
        args.append(id)
        _ = try await Shell.run("docker", args: args, extraEnv: extraDockerEnv())
    }
}


