import SwiftUI

@main
struct DevDeskApp: App {
    @StateObject private var viewModel = DashboardViewModel()

    var body: some Scene {
        MenuBarExtra("DevDesk", systemImage: "hammer.fill") {
            DashboardMenu(vm: viewModel)
        }
        .menuBarExtraStyle(.window)

        Settings {
            PreferencesView(vm: viewModel)
        }
    }
}


