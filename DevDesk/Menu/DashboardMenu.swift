import SwiftUI
import AppKit

struct DashboardMenu: View {
    @ObservedObject var vm: DashboardViewModel
    @State private var screen: MenuScreen = .home

    var body: some View {
        ThemedBackground {
        VStack(alignment: .leading, spacing: 12) {
            if screen != .home {
                HStack {
                    Button {
                        screen = .home
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                    }
                    .buttonStyle(.link)
                    Spacer()
                }
            }

            switch screen {
            case .home:
                VStack(alignment: .leading, spacing: 12) {
                    DashboardView(vm: vm)
                    Divider()
                    HStack {
                        Button("Refresh Now") { Task { await vm.refreshAll() } }
                        Spacer()
                        Button("AI Clean-Up…") { screen = .cleanup }
                    }
                    HStack {
                        Button("Preferences…") { screen = .preferences }
                        Spacer()
                        Button("Quit") { NSApplication.shared.terminate(nil) }
                    }
                }
            case .preferences:
                PreferencesCanvas(vm: vm)
                    .glassCard()
            case .cleanup:
                CleanupCanvas(vm: vm)
                    .glassCard()
            }
        }
        .padding(12)
        .frame(width: screen == .home ? 420 : 560)
        }
    }

    private func openSettings() {
        NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
    }
}

private enum MenuScreen { case home, preferences, cleanup }

private struct CleanupCanvas: View {
    @ObservedObject var vm: DashboardViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AI Clean-Up").font(.headline)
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
        .frame(minWidth: 420, minHeight: 320)
    }
}

private struct PreferencesCanvas: View {
    @ObservedObject var vm: DashboardViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Preferences").font(.headline)
            PreferencesView(vm: vm)
        }
        .frame(minWidth: 420)
    }
}


