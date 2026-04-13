import SwiftUI

struct ContentView: View {
    @EnvironmentObject var manager: PressureManager

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Status", systemImage: "cloud") }

            GraphView()
                .tabItem { Label("Graph", systemImage: "chart.line.uptrend.xyaxis") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .onAppear {
            manager.startMonitoring()
        }
    }
}
