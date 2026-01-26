import CoreData
import SwiftUI

struct ItemDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.managedObjectContext) private var viewContext

    @ObservedObject var item: Item
    @StateObject private var storageService = StorageService.shared

    @State private var editedText: String
    @State private var editedCategory: Category
    @State private var showDeleteConfirmation = false

    init(item: Item) {
        self.item = item
        self._editedText = State(initialValue: item.text ?? "")
        self._editedCategory = State(initialValue: item.category)
    }

    private var hasChanges: Bool {
        editedText != item.text || editedCategory != item.category
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.base.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 24) {
                        // Content section
                        VStack(alignment: .leading, spacing: 12) {
                            sectionHeader("Content", icon: "doc.text")

                            TextField("Text", text: $editedText, axis: .vertical)
                                .font(ThemeTypography.body)
                                .foregroundStyle(Theme.text)
                                .lineLimit(3...10)
                                .padding(16)
                                .background(
                                    RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                        .fill(Theme.surface0)
                                )
                        }

                        // Category section
                        VStack(alignment: .leading, spacing: 12) {
                            sectionHeader("Category", icon: "tag")

                            HStack(spacing: 10) {
                                ForEach(Category.allCases) { category in
                                    CategoryPill(
                                        category: category,
                                        isSelected: editedCategory == category
                                    ) {
                                        withAnimation(.spring(response: 0.3)) {
                                            editedCategory = category
                                        }
                                    }
                                }
                            }
                        }

                        // Status section (for tasks)
                        if item.category == .task {
                            VStack(alignment: .leading, spacing: 12) {
                                sectionHeader("Status", icon: "checkmark.circle")

                                HStack {
                                    Text("Completed")
                                        .font(ThemeTypography.body)
                                        .foregroundStyle(Theme.text)

                                    Spacer()

                                    Toggle("", isOn: Binding(
                                        get: { item.isCompleted },
                                        set: { newValue in
                                            do {
                                                if newValue {
                                                    try storageService.completeItem(item)
                                                } else {
                                                    try storageService.uncompleteItem(item)
                                                }
                                            } catch {
                                                print("Failed to update status: \(error)")
                                            }
                                        }
                                    ))
                                    .tint(Theme.green)
                                }
                                .padding(16)
                                .background(
                                    RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                        .fill(Theme.surface0)
                                )
                            }
                        }

                        // Details section
                        VStack(alignment: .leading, spacing: 12) {
                            sectionHeader("Details", icon: "info.circle")

                            VStack(spacing: 0) {
                                detailRow("Created", value: formatDate(item.createdAt))

                                if let completedAt = item.completedAt {
                                    Divider()
                                        .background(Theme.surface2)
                                    detailRow("Completed", value: formatDate(completedAt))
                                }

                                Divider()
                                    .background(Theme.surface2)

                                HStack {
                                    Text("Confidence")
                                        .font(ThemeTypography.body)
                                        .foregroundStyle(Theme.text)

                                    Spacer()

                                    HStack(spacing: 6) {
                                        Text("\(Int(item.confidence * 100))%")
                                            .font(ThemeTypography.body)
                                            .foregroundStyle(Theme.subtext1)

                                        if item.confidence < 0.7 {
                                            Image(systemName: "exclamationmark.triangle.fill")
                                                .font(.system(size: 12))
                                                .foregroundStyle(Theme.yellow)
                                        }
                                    }
                                }
                                .padding(16)
                            }
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                    .fill(Theme.surface0)
                            )
                        }

                        // Original transcription section
                        if let capture = item.capture, let transcription = capture.rawTranscription {
                            VStack(alignment: .leading, spacing: 12) {
                                sectionHeader("Original Transcription", icon: "waveform")

                                Text(transcription)
                                    .font(ThemeTypography.caption)
                                    .italic()
                                    .foregroundStyle(Theme.subtext0)
                                    .padding(16)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                            .fill(Theme.mantle)
                                    )
                            }
                        }

                        // Delete button
                        Button {
                            showDeleteConfirmation = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "trash")
                                    .font(.system(size: 14, weight: .medium))
                                Text("Delete Item")
                                    .font(ThemeTypography.headline)
                            }
                            .foregroundStyle(Theme.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                    .stroke(Theme.red.opacity(0.5), lineWidth: 1.5)
                            )
                        }
                        .padding(.top, 8)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Item Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(Theme.subtext0)
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
                    .fontWeight(.semibold)
                    .foregroundStyle(hasChanges && !editedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Theme.teal : Theme.overlay0)
                    .disabled(!hasChanges || editedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .confirmationDialog("Delete Item", isPresented: $showDeleteConfirmation) {
                Button("Delete", role: .destructive) {
                    deleteItem()
                }
            } message: {
                Text("Are you sure you want to delete this item? This action cannot be undone.")
            }
        }
        .presentationBackground(Theme.base)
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

    private func detailRow(_ label: String, value: String) -> some View {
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

    private func formatDate(_ date: Date?) -> String {
        guard let date = date else { return "Unknown" }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    private func saveChanges() {
        do {
            try storageService.updateItem(
                item,
                text: editedText.trimmingCharacters(in: .whitespacesAndNewlines),
                category: editedCategory
            )
            dismiss()
        } catch {
            print("Failed to save changes: \(error)")
        }
    }

    private func deleteItem() {
        do {
            try storageService.deleteItem(item)
            dismiss()
        } catch {
            print("Failed to delete: \(error)")
        }
    }
}

// MARK: - Category Pill

struct CategoryPill: View {
    let category: Category
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: category.icon)
                    .font(.system(size: 16, weight: .medium))

                Text(category.displayName)
                    .font(ThemeTypography.caption2)
            }
            .foregroundStyle(isSelected ? .white : category.color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                    .fill(isSelected ? category.color : category.color.opacity(0.15))
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    let item = Item(context: StorageService.shared.viewContext)
    item.id = UUID()
    item.text = "Buy groceries from the store"
    item.categoryRaw = "task"
    item.createdAt = Date()
    item.confidence = 0.85

    return ItemDetailView(item: item)
        .environment(\.managedObjectContext, StorageService.shared.viewContext)
}
