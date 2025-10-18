import SwiftUI

struct DashboardView: View {
    @ObservedObject var vm: DashboardViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionCard(title: "Docker", subtitle: vm.lastUpdatedString(for: "Docker")) {
                if vm.isLoadingDocker { ProgressView() } else if vm.dockerContainers.isEmpty { Text("No containers.") } else {
                    ForEach(vm.dockerContainers, id: \._id) { c in
                        HStack {
                            Text(c.names)
                            Spacer()
                            Text(c.state)
                                .foregroundStyle(c.state == "running" ? .green : .secondary)
                            Button("Kill") { Task { await vm.dockerKill(id: c._id) } }
                            Button("Remove") { Task { await vm.dockerRemove(id: c._id) } }
                        }
                    }
                }
            }
            SectionCard(title: "Ports", subtitle: vm.lastUpdatedString(for: "Ports")) {
                if vm.isLoadingPorts { ProgressView() } else if vm.listeningPorts.isEmpty { Text("No listeners.") } else {
                    ForEach(vm.listeningPorts, id: \._key) { p in
                        HStack {
                            Text("\(p.command) :\(p.port)")
                            Spacer()
                            Text("PID \(p.pid)").foregroundStyle(.secondary)
                            Button("Kill PID") { Task { await vm.killPID(p.pid) } }
                        }
                    }
                }
            }
            SectionCard(title: "Git", subtitle: vm.lastUpdatedString(for: "Git")) {
                if vm.isLoadingGit {
                    ProgressView()
                } else if let g = vm.gitInfo {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("\(g.repoName) – \(g.branch)\(g.dirty ? "*" : "")")
                            Spacer()
                            if g.ahead > 0 || g.behind > 0 {
                                Text("↑\(g.ahead) ↓\(g.behind)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        if g.stagedCount + g.unstagedCount + g.untrackedCount > 0 {
                            HStack(spacing: 8) {
                                if g.stagedCount > 0 { Text("staged: \(g.stagedCount)").font(.caption) }
                                if g.unstagedCount > 0 { Text("unstaged: \(g.unstagedCount)").font(.caption) }
                                if g.untrackedCount > 0 { Text("untracked: \(g.untrackedCount)").font(.caption) }
                            }
                            .foregroundStyle(.secondary)
                        }
                        HStack(spacing: 10) {
                            Button("Fetch") { Task { await vm.gitFetch() } }
                            Button("Pull --rebase") { Task { await vm.gitPullRebase() } }
                            Button("Open Repo") { vm.openRepoInFinder() }
                        }
                    }
                } else {
                    Text("No repo detected.")
                }
            }
            SectionCard(title: "Runtimes", subtitle: vm.lastUpdatedString(for: "Runtimes")) {
                if vm.isLoadingProcesses { ProgressView() } else if vm.processUsages.isEmpty { Text("No runtime activity.") } else {
                    ForEach(vm.processUsages, id: \.name) { u in
                        DisclosureGroup {
                            ForEach(u.processes, id: \.pid) { pr in
                                HStack {
                                    Text("PID \(pr.pid)")
                                    Spacer()
                                    Button("Kill PID") { Task { await vm.killPID(pr.pid) } }
                                }
                            }
                        } label: {
                            HStack {
                                Text(u.name)
                                Spacer()
                                Text(String(format: "CPU %.1f%% · MEM %.1f%%", u.totalCPU, u.totalMem)).foregroundStyle(.secondary)
                                Button("Kill All") { Task { await vm.killAllRuntime(name: u.name) } }
                            }
                        }
                    }
                }
            }
        }
        .padding(.bottom, 4)
    }

    private func sectionHeader(_ title: String) -> some View { EmptyView() }
}


