import SwiftUI

struct PreferencesView: View {
    @ObservedObject var vm: DashboardViewModel
    @AppStorage("themeStyle") private var themeStyle: String = ThemeStyle.hybrid.rawValue
    @AppStorage("glassIntensity") private var glassIntensity: Double = 0.8
    @AppStorage("preferredEditor") private var preferredEditor: String = EditorApp.code.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Preferences")
                .font(.headline)
                .padding(.bottom, 4)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 10) {
                GridRow {
                    Text("Active Folder")
                        .gridColumnAlignment(.trailing)
                    HStack(spacing: 8) {
                        Text(vm.activeFolderPath?.path ?? "None selected")
                            .lineLimit(2)
                            .font(.callout)
                        Spacer(minLength: 8)
                        Button("Choose…") { vm.chooseActiveFolder() }
                    }
                }

                GridRow {
                    Text("Watched Ports")
                        .gridColumnAlignment(.trailing)
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("e.g. 3000,3001,3002", text: $vm.watchedPortsCSV)
                            .textFieldStyle(.roundedBorder)
                            .font(.callout)
                        Text("Comma-separated. Only these ports will be shown in Ports.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                GridRow {
                    Text("Theme")
                        .gridColumnAlignment(.trailing)
                    VStack(alignment: .leading, spacing: 8) {
                        Picker("Theme", selection: $themeStyle) {
                            Text("Plain").tag(ThemeStyle.plain.rawValue)
                            Text("Hybrid").tag(ThemeStyle.hybrid.rawValue)
                            Text("Glass").tag(ThemeStyle.glass.rawValue)
                        }
                        .pickerStyle(.segmented)
                        HStack {
                            Text("Glass Intensity")
                            Slider(value: $glassIntensity, in: 0.4...1.0)
                        }
                    }
                }

                GridRow {
                    Text("Open Repo With")
                        .gridColumnAlignment(.trailing)
                    Picker("Open Repo With", selection: $preferredEditor) {
                        Text("VS Code").tag(EditorApp.code.rawValue)
                        Text("Cursor").tag(EditorApp.cursor.rawValue)
                    }
                    .pickerStyle(.segmented)
                }

                GridRow {
                    Text("Refresh Intervals")
                        .gridColumnAlignment(.trailing)
                    VStack(alignment: .leading, spacing: 6) {
                        HStack { Text("Processes"); Spacer(); Stepper(value: $vm.intervalProcesses, in: 3...60, step: 1) { Text("\(vm.intervalProcesses)s") }.frame(width: 140) }
                        HStack { Text("Ports"); Spacer(); Stepper(value: $vm.intervalPorts, in: 5...120, step: 1) { Text("\(vm.intervalPorts)s") }.frame(width: 140) }
                        HStack { Text("Docker"); Spacer(); Stepper(value: $vm.intervalDocker, in: 10...180, step: 5) { Text("\(vm.intervalDocker)s") }.frame(width: 140) }
                        HStack { Text("Git"); Spacer(); Stepper(value: $vm.intervalGit, in: 10...300, step: 5) { Text("\(vm.intervalGit)s") }.frame(width: 140) }
                    }
                }
            }
        }
        .padding(12)
        .glassCard()
    }
}


