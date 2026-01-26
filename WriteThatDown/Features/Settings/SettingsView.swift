import SwiftUI

struct SettingsView: View {
    @StateObject private var notificationService = NotificationService.shared
    @State private var showArchivedItems = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Daily Digest", isOn: $notificationService.digestEnabled)

                    if notificationService.digestEnabled {
                        DatePicker(
                            "Notification Time",
                            selection: $notificationService.digestTime,
                            displayedComponents: .hourAndMinute
                        )
                    }
                } header: {
                    Label("Notifications", systemImage: "bell")
                } footer: {
                    Text("Receive a daily reminder to review your captured thoughts.")
                }

                if notificationService.digestEnabled && !notificationService.isAuthorized {
                    Section {
                        Button {
                            Task {
                                await notificationService.requestAuthorization()
                            }
                        } label: {
                            Label("Enable Notifications", systemImage: "bell.badge")
                        }
                    } footer: {
                        Text("Notifications are not enabled. Tap to grant permission.")
                    }
                }

                #if DEBUG
                Section("Debug") {
                    Button("Send Test Notification") {
                        Task {
                            await notificationService.sendTestNotification()
                        }
                    }
                }
                #endif

                Section {
                    NavigationLink {
                        ArchivedItemsView()
                    } label: {
                        Label("Archived Items", systemImage: "archivebox")
                    }
                } header: {
                    Label("Data", systemImage: "externaldrive")
                }

                Section {
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Build", value: buildNumber)
                } header: {
                    Label("About", systemImage: "info.circle")
                }
            }
            .navigationTitle("Settings")
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

struct ArchivedItemsView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var storageService = StorageService.shared

    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \Item.archivedAt, ascending: false)],
        predicate: NSPredicate(format: "archivedAt != nil"),
        animation: .default
    )
    private var archivedItems: FetchedResults<Item>

    var body: some View {
        Group {
            if archivedItems.isEmpty {
                ContentUnavailableView {
                    Label("No Archived Items", systemImage: "archivebox")
                } description: {
                    Text("Items you archive will appear here.")
                }
            } else {
                List {
                    ForEach(archivedItems) { item in
                        ArchivedItemRow(item: item)
                            .swipeActions(edge: .leading) {
                                Button {
                                    unarchiveItem(item)
                                } label: {
                                    Label("Restore", systemImage: "arrow.uturn.backward")
                                }
                                .tint(.blue)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    deleteItem(item)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                }
            }
        }
        .navigationTitle("Archived")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func unarchiveItem(_ item: Item) {
        do {
            try storageService.unarchiveItem(item)
        } catch {
            print("Failed to unarchive: \(error)")
        }
    }

    private func deleteItem(_ item: Item) {
        do {
            try storageService.deleteItem(item)
        } catch {
            print("Failed to delete: \(error)")
        }
    }
}

struct ArchivedItemRow: View {
    @ObservedObject var item: Item

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: item.category.icon)
                    .foregroundStyle(item.category.color)

                Text(item.text ?? "")
                    .lineLimit(2)
            }

            if let archivedAt = item.archivedAt {
                Text("Archived \(archivedAt, style: .relative) ago")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    SettingsView()
}
