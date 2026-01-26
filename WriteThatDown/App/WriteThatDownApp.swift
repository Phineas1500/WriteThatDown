import SwiftUI

@main
struct WriteThatDownApp: App {
    @StateObject private var storageService = StorageService.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, storageService.viewContext)
        }
    }
}
