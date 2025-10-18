import SwiftUI

struct PreferencesView: View {
    @ObservedObject var vm: DashboardViewModel

    var body: some View {
        Form {
            Section("Active Folder") {
                HStack {
                    Text(vm.activeFolderPath?.path ?? "None selected")
                        .lineLimit(2)
                    Spacer()
                    Button("Choose…") { vm.chooseActiveFolder() }
                }
            }
            Section("Refresh Intervals (seconds)") {
                Stepper(value: $vm.intervalProcesses, in: 3...60, step: 1) { Text("Processes: \(vm.intervalProcesses)s") }
                Stepper(value: $vm.intervalPorts, in: 5...120, step: 1) { Text("Ports: \(vm.intervalPorts)s") }
                Stepper(value: $vm.intervalDocker, in: 10...180, step: 5) { Text("Docker: \(vm.intervalDocker)s") }
                Stepper(value: $vm.intervalGit, in: 10...300, step: 5) { Text("Git: \(vm.intervalGit)s") }
            }
        }
        .padding(20)
        .frame(width: 520)
    }
}

