import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @StateObject private var captureManager = CaptureManager()

    var body: some View {
        TabView(selection: $selectedTab) {
            CaptureView()
                .tabItem {
                    Label("Capture", systemImage: selectedTab == 0 ? "mic.circle.fill" : "mic.circle")
                }
                .tag(0)

            ItemListView()
                .tabItem {
                    Label("Items", systemImage: selectedTab == 1 ? "list.bullet.circle.fill" : "list.bullet.circle")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: selectedTab == 2 ? "gearshape.fill" : "gearshape")
                }
                .tag(2)
        }
        .tint(Theme.red)
        .onReceive(NotificationCenter.default.publisher(for: .startCapture)) { _ in
            selectedTab = 0
            Task {
                try? await Task.sleep(for: .milliseconds(300))
                await captureManager.startRecording()
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, StorageService.shared.viewContext)
}
