import SwiftUI

struct DashboardView: View {
    @ObservedObject var vm: DashboardViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Section(header: sectionHeader("Docker")) {
                if vm.isLoadingDocker { ProgressView() } else if vm.dockerContainers.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("No containers.")
                        if !vm.dockerStatusMessage.isEmpty {
                            Text(vm.dockerStatusMessage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } else {
                    ForEach(vm.dockerContainers, id: \._id) { c in
                        HStack {
                            Text(c.names)
                            Spacer()
                            Text(c.state)
                                .foregroundStyle(c.state == "running" ? .green : .secondary)
                        }
                    }
                }
            }
            Section(header: sectionHeader("Ports")) {
                if vm.isLoadingPorts { ProgressView() } else if vm.listeningPorts.isEmpty { Text("No listeners.") } else {
                    ForEach(vm.listeningPorts, id: \._key) { p in
                        HStack { Text("\(p.command) :\(p.port)"); Spacer(); Text("PID \(p.pid)").foregroundStyle(.secondary) }
                    }
                }
            }
            Section(header: sectionHeader("Git")) {
                if vm.isLoadingGit { ProgressView() } else if let g = vm.gitInfo { Text("\(g.repoName) – \(g.branch)\(g.dirty ? "*" : "")") } else { Text("No repo detected.") }
            }
            Section(header: sectionHeader("Runtimes")) {
                if vm.isLoadingProcesses { ProgressView() } else if vm.processUsages.isEmpty { Text("No runtime activity.") } else {
                    ForEach(vm.processUsages, id: \.name) { u in
                        HStack { Text(u.name); Spacer(); Text(String(format: "CPU %.1f%% · MEM %.1f%%", u.totalCPU, u.totalMem)).foregroundStyle(.secondary) }
                    }
                }
            }
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        HStack { Text(title).font(.headline); Spacer(); Text(vm.lastUpdatedString(for: title)).font(.caption).foregroundStyle(.secondary) }
    }
}

