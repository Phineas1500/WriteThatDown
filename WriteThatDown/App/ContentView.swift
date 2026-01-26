import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @StateObject private var captureManager = CaptureManager()

    var body: some View {
        TabView(selection: $selectedTab) {
            CaptureView()
                .tabItem {
                    Label("Capture", systemImage: "mic.circle")
                }
                .tag(0)

            ItemListView()
                .tabItem {
                    Label("Items", systemImage: "list.bullet")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(2)
        }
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
