import SwiftUI
import Combine
import AppKit

final class DashboardViewModel: ObservableObject {
    // MARK: - Published state
    @Published var dockerContainers: [DockerContainer] = []
    @Published var listeningPorts: [ListeningPort] = []
    @Published var gitInfo: GitInfo?
    @Published var processUsages: [ProcessUsage] = []

    @Published var isLoadingDocker = false
    @Published var isLoadingPorts = false
    @Published var isLoadingGit = false
    @Published var isLoadingProcesses = false

    @AppStorage("activeFolderPath") var activeFolderPathString: String = ""
    var activeFolderPath: URL? { activeFolderPathString.isEmpty ? nil : URL(fileURLWithPath: activeFolderPathString) }

    // Watched ports (comma-separated list in preferences)
    @AppStorage("watchedPortsCSV") var watchedPortsCSV: String = ""
    var watchedPorts: [Int] {
        watchedPortsCSV
            .split(whereSeparator: { $0 == "," || $0.isWhitespace })
            .compactMap { Int($0) }
            .filter { $0 > 0 && $0 < 65536 }
    }

    // Intervals
    @AppStorage("intervalProcesses") var intervalProcesses: Int = 5
    @AppStorage("intervalPorts") var intervalPorts: Int = 10
    @AppStorage("intervalDocker") var intervalDocker: Int = 20
    @AppStorage("intervalGit") var intervalGit: Int = 30

    // Editor preference
    @AppStorage("preferredEditor") var preferredEditor: String = EditorApp.code.rawValue

    // Cleanup
    @Published var presentCleanup = false
    @Published var isLoadingCleanupPreview = false
    @Published var cleanupPreview: String?
    var canRunCleanup: Bool { cleanupPreview?.isEmpty == false }

    // Last updated
    private var lastUpdated: [String: Date] = [:]

    // Timers
    private var timers: [String: Task<Void, Never>] = [:]

    init() {
        startTimers()
        Task {
            await ensureActiveFolder()
            await refreshAll()
        }
    }

    func startTimers() {
        cancelTimers()
        timers["processes"] = Task.detached { [weak self] in await self?.loop(key: "processes", intervalKey: \.intervalProcesses) { await self?.refreshProcesses() } }
        timers["ports"] = Task.detached { [weak self] in await self?.loop(key: "ports", intervalKey: \.intervalPorts) { await self?.refreshPorts() } }
        timers["docker"] = Task.detached { [weak self] in await self?.loop(key: "docker", intervalKey: \.intervalDocker) { await self?.refreshDocker() } }
        timers["git"] = Task.detached { [weak self] in await self?.loop(key: "git", intervalKey: \.intervalGit) { await self?.refreshGit() } }
    }

    func cancelTimers() {
        timers.values.forEach { $0.cancel() }
        timers.removeAll()
    }

    private func loop(key: String, intervalKey: ReferenceWritableKeyPath<DashboardViewModel, Int>, _ action: @escaping () async -> Void) async {
        while !Task.isCancelled {
            await action()
            try? await Task.sleep(nanoseconds: UInt64(max(1, self[keyPath: intervalKey])) * 1_000_000_000)
        }
    }

    @MainActor
    func refreshAll() async {
        async let a = refreshDocker()
        async let b = refreshPorts()
        async let c = refreshGit()
        async let d = refreshProcesses()
        _ = await (a, b, c, d)
    }

    // MARK: - Cleanup
    func generateCleanupPreview() async {
        await MainActor.run { isLoadingCleanupPreview = true; cleanupPreview = nil }
        defer { Task { await MainActor.run { isLoadingCleanupPreview = false } } }
        let preview = await CleanupService.preview()
        await MainActor.run { self.cleanupPreview = preview }
    }

    func runCleanup() async {
        let result = await CleanupService.execute()
        await MainActor.run { self.cleanupPreview = (self.cleanupPreview ?? "") + "\n\n" + result }
    }

    // MARK: - Section refreshers
    @MainActor private func mark(_ key: String) { lastUpdated[key] = Date() }
    func lastUpdatedString(for key: String) -> String {
        if let d = lastUpdated[key] { return d.formatted(date: .omitted, time: .shortened) }
        return ""
    }

    func chooseActiveFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK { activeFolderPathString = panel.url?.path ?? "" }
    }

    func ensureActiveFolder() async {
        if activeFolderPath == nil {
            if let url = await ActiveFolderService.frontmostFinderFolder() {
                await MainActor.run { self.activeFolderPathString = url.path }
            } else {
                await MainActor.run { self.activeFolderPathString = ActiveFolderService.homeDirectory.path }
            }
        }
    }

    @MainActor
    func refreshDocker() async {
        isLoadingDocker = true
        defer { isLoadingDocker = false; mark("Docker") }
        dockerContainers = await DockerService.listContainers()
        if dockerContainers.isEmpty {
            if let err = try? await Shell.run("docker", args: ["version"], timeout: 5) {
                print("[Docker ok] \(err)\nBut no containers returned by parser")
            }
        }
    }

    @MainActor
    func refreshPorts() async {
        isLoadingPorts = true
        defer { isLoadingPorts = false; mark("Ports") }
        let watched = watchedPorts
        listeningPorts = await PortsService.listListening(watched: watched.isEmpty ? nil : watched)
    }

    @MainActor
    func refreshGit() async {
        isLoadingGit = true
        defer { isLoadingGit = false; mark("Git") }
        guard let path = activeFolderPath else { gitInfo = nil; return }
        gitInfo = await GitService.status(at: path)
    }

    @MainActor
    func refreshProcesses() async {
        isLoadingProcesses = true
        defer { isLoadingProcesses = false; mark("Runtimes") }
        processUsages = await ProcessService.aggregateRuntimes()
    }

    // MARK: - Actions
    @MainActor
    func dockerKill(id: String) async {
        _ = try? await DockerService.kill(id: id)
        await refreshDocker()
    }

    @MainActor
    func dockerRemove(id: String) async {
        _ = try? await DockerService.remove(id: id)
        await refreshDocker()
    }

    @MainActor
    func killPID(_ pid: Int) async {
        _ = try? await ProcessService.kill(pid: pid)
        await refreshProcesses()
        await refreshPorts()
    }

    @MainActor
    func killAllRuntime(name: String) async {
        guard let group = processUsages.first(where: { $0.name == name }) else { return }
        await ProcessService.killAll(pids: group.processes.map { $0.pid })
        await refreshProcesses()
        await refreshPorts()
    }

    // MARK: - Git Actions
    @MainActor
    func gitFetch() async {
        guard let path = activeFolderPath else { return }
        _ = try? await Shell.run("git", args: ["-C", escape(path.path), "fetch", "--all", "--prune"], timeout: 15)
        await refreshGit()
    }

    @MainActor
    func gitPullRebase() async {
        guard let path = activeFolderPath else { return }
        _ = try? await Shell.run("git", args: ["-C", escape(path.path), "pull", "--rebase", "--autostash"], timeout: 30)
        await refreshGit()
    }

    @MainActor
    func openRepoInFinder() {
        guard let g = gitInfo else { return }
        let choice = EditorApp(rawValue: preferredEditor) ?? .code
        Task { await EditorService.open(path: g.rootPath, editor: choice) }
    }

    private func escape(_ s: String) -> String { "\"\(s.replacingOccurrences(of: "\"", with: "\\\""))\"" }
}

// MARK: - Models
struct DockerContainer: Equatable {
    let _id: String
    let image: String
    let status: String
    let names: String
    let state: String
}

struct ListeningPort: Equatable {
    let _key: String
    let pid: Int
    let command: String
    let port: Int
    let proto: String
}

struct GitInfo: Equatable {
    let repoName: String
    let branch: String
    let rootPath: String
    let dirty: Bool
    let ahead: Int
    let behind: Int
    let stagedCount: Int
    let unstagedCount: Int
    let untrackedCount: Int
}

struct PIDUsage: Equatable { let pid: Int; let cpu: Double; let mem: Double }
struct ProcessUsage: Equatable { let name: String; let totalCPU: Double; let totalMem: Double; let processes: [PIDUsage] }

// MARK: - Cleanup service stub
enum CleanupService {
    static func preview() async -> String {
        var lines: [String] = []
        if let dockerDf = try? await Shell.run("docker", args: ["system", "df"]) { lines.append("[docker system df]\n" + dockerDf) }
        if let dangling = try? await Shell.run("docker", args: ["volume", "ls", "-qf", "dangling=true"]) { lines.append("[dangling volumes]\n" + dangling) }
        if let brewDry = try? await Shell.run("brew", args: ["cleanup", "-n"]) { lines.append("[brew cleanup -n]\n" + brewDry) }
        if lines.isEmpty { return "No tools available (docker/brew not found)." }
        return lines.joined(separator: "\n\n")
    }

    static func execute() async -> String {
        var lines: [String] = []
        if let pruned = try? await Shell.run("docker", args: ["system", "prune", "-f"], timeout: 60) { lines.append("[docker prune]\n" + pruned) }
        if let brew = try? await Shell.run("brew", args: ["cleanup"], timeout: 120) { lines.append("[brew cleanup]\n" + brew) }
        return lines.joined(separator: "\n\n")
    }
}


