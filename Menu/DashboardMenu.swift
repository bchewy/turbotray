import SwiftUI
import AppKit

struct DashboardMenu: View {
    @ObservedObject var vm: DashboardViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            DashboardView(vm: vm)
            Divider()
            HStack {
                Button("Refresh Now") { Task { await vm.refreshAll() } }
                Spacer()
                Button("AI Clean-Up…") { vm.presentCleanup = true }
            }
            HStack {
                Button("Preferences…") { openSettings() }
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
            }
        }
        .padding(12)
        .frame(minWidth: 420)
        .sheet(isPresented: $vm.presentCleanup) {
            CleanupSheet(vm: vm)
        }
    }

    private func openSettings() {
        NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
    }
}

struct CleanupSheet: View {
    @ObservedObject var vm: DashboardViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AI Clean-Up Preview").font(.headline)
            if let preview = vm.cleanupPreview {
                ScrollView { Text(preview).font(.system(.body, design: .monospaced)).frame(maxWidth: .infinity, alignment: .leading) }
            } else if vm.isLoadingCleanupPreview {
                ProgressView("Generating preview…")
            } else {
                Text("No preview yet. Tap Generate.")
            }
            HStack {
                Button("Generate Preview") { Task { await vm.generateCleanupPreview() } }
                Spacer()
                Button("Run Cleanup") { Task { await vm.runCleanup() } }
                    .disabled(!vm.canRunCleanup)
            }
        }
        .padding(16)
        .frame(minWidth: 520, minHeight: 360)
    }
}

