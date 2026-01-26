import SwiftUI

struct SettingsView: View {
    @StateObject private var notificationService = NotificationService.shared
    @State private var showArchivedItems = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.base.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Title header
                        Text("Settings")
                            .font(ThemeTypography.largeTitle)
                            .foregroundStyle(Theme.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, 8)

                        // Notifications section
                        VStack(alignment: .leading, spacing: 12) {
                            sectionHeader("Notifications", icon: "bell")

                            VStack(spacing: 0) {
                                // Digest toggle
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Daily Digest")
                                            .font(ThemeTypography.body)
                                            .foregroundStyle(Theme.text)

                                        Text("Receive a daily reminder to review your thoughts")
                                            .font(ThemeTypography.caption)
                                            .foregroundStyle(Theme.subtext0)
                                    }

                                    Spacer()

                                    Toggle("", isOn: $notificationService.digestEnabled)
                                        .tint(Theme.teal)
                                }
                                .padding(16)

                                if notificationService.digestEnabled {
                                    Divider()
                                        .background(Theme.surface2)

                                    HStack {
                                        Text("Notification Time")
                                            .font(ThemeTypography.body)
                                            .foregroundStyle(Theme.text)

                                        Spacer()

                                        DatePicker(
                                            "",
                                            selection: $notificationService.digestTime,
                                            displayedComponents: .hourAndMinute
                                        )
                                        .labelsHidden()
                                        .tint(Theme.teal)
                                    }
                                    .padding(16)
                                }
                            }
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                    .fill(Theme.surface0)
                            )

                            // Permission request
                            if notificationService.digestEnabled && !notificationService.isAuthorized {
                                Button {
                                    Task {
                                        await notificationService.requestAuthorization()
                                    }
                                } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: "bell.badge")
                                            .font(.system(size: 16, weight: .medium))

                                        VStack(alignment: .leading, spacing: 2) {
                                            Text("Enable Notifications")
                                                .font(ThemeTypography.headline)

                                            Text("Tap to grant permission")
                                                .font(ThemeTypography.caption)
                                                .opacity(0.8)
                                        }

                                        Spacer()

                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 12, weight: .semibold))
                                    }
                                    .foregroundStyle(.white)
                                    .padding(16)
                                    .background(
                                        RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                            .fill(
                                                LinearGradient(
                                                    colors: [Theme.yellow, Theme.peach],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                )
                                            )
                                    )
                                }
                            }
                        }

                        // Data section
                        VStack(alignment: .leading, spacing: 12) {
                            sectionHeader("Data", icon: "externaldrive")

                            NavigationLink {
                                ArchivedItemsView()
                            } label: {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(Theme.blue.opacity(0.15))
                                            .frame(width: 36, height: 36)

                                        Image(systemName: "archivebox")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Theme.blue)
                                    }

                                    Text("Archived Items")
                                        .font(ThemeTypography.body)
                                        .foregroundStyle(Theme.text)

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Theme.overlay0)
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                        .fill(Theme.surface0)
                                )
                            }
                        }

                        #if DEBUG
                        // Debug section
                        VStack(alignment: .leading, spacing: 12) {
                            sectionHeader("Debug", icon: "ladybug")

                            Button {
                                Task {
                                    await notificationService.sendTestNotification()
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(Theme.lavender.opacity(0.15))
                                            .frame(width: 36, height: 36)

                                        Image(systemName: "bell.and.waves.left.and.right")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(Theme.lavender)
                                    }

                                    Text("Send Test Notification")
                                        .font(ThemeTypography.body)
                                        .foregroundStyle(Theme.text)

                                    Spacer()
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                        .fill(Theme.surface0)
                                )
                            }
                        }
                        #endif

                        // About section
                        VStack(alignment: .leading, spacing: 12) {
                            sectionHeader("About", icon: "info.circle")

                            VStack(spacing: 0) {
                                aboutRow("Version", value: appVersion)

                                Divider()
                                    .background(Theme.surface2)

                                aboutRow("Build", value: buildNumber)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                    .fill(Theme.surface0)
                            )
                        }

                        // App branding
                        VStack(spacing: 8) {
                            Text("Write That Down")
                                .font(ThemeTypography.headline)
                                .foregroundStyle(Theme.red)

                            Text("Capture your thoughts, on device")
                                .font(ThemeTypography.caption)
                                .foregroundStyle(Theme.subtext0)
                        }
                        .padding(.top, 16)
                        .padding(.bottom, 32)
                    }
                    .padding(20)
                }
            }
            .navigationBarHidden(true)
        }
    }

    private func sectionHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
            Text(title)
                .font(ThemeTypography.caption)
                .fontWeight(.semibold)
        }
        .foregroundStyle(Theme.subtext0)
        .textCase(.uppercase)
    }

    private func aboutRow(_ label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(ThemeTypography.body)
                .foregroundStyle(Theme.text)

            Spacer()

            Text(value)
                .font(ThemeTypography.body)
                .foregroundStyle(Theme.subtext1)
        }
        .padding(16)
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}

// MARK: - Archived Items View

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
        ZStack {
            Theme.base.ignoresSafeArea()

            Group {
                if archivedItems.isEmpty {
                    emptyState
                } else {
                    archivedList
                }
            }
        }
        .navigationTitle("Archived")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var emptyState: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Theme.surface0.opacity(0.5))
                    .frame(width: 100, height: 100)

                Image(systemName: "archivebox")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(Theme.subtext0)
            }

            VStack(spacing: 8) {
                Text("No Archived Items")
                    .font(ThemeTypography.headline)
                    .foregroundStyle(Theme.text)

                Text("Items you archive will appear here")
                    .font(ThemeTypography.subheadline)
                    .foregroundStyle(Theme.subtext0)
            }
        }
    }

    private var archivedList: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(archivedItems) { item in
                    ArchivedItemRow(item: item)
                        .contextMenu {
                            Button {
                                unarchiveItem(item)
                            } label: {
                                Label("Restore", systemImage: "arrow.uturn.backward")
                            }

                            Button(role: .destructive) {
                                deleteItem(item)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                }
            }
            .padding(20)
        }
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

// MARK: - Archived Item Row

struct ArchivedItemRow: View {
    @ObservedObject var item: Item

    var body: some View {
        HStack(spacing: 12) {
            // Category icon
            ZStack {
                Circle()
                    .fill(item.category.color.opacity(0.1))
                    .frame(width: 36, height: 36)

                Image(systemName: item.category.icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(item.category.color.opacity(0.6))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(item.text ?? "")
                    .font(ThemeTypography.body)
                    .foregroundStyle(Theme.subtext1)
                    .lineLimit(2)

                if let archivedAt = item.archivedAt {
                    HStack(spacing: 4) {
                        Image(systemName: "archivebox")
                            .font(.system(size: 10))
                        Text("Archived \(archivedAt, style: .relative) ago")
                            .font(ThemeTypography.caption2)
                    }
                    .foregroundStyle(Theme.subtext0)
                }
            }

            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                .fill(Theme.surface0.opacity(0.5))
        )
    }
}

#Preview {
    SettingsView()
}
