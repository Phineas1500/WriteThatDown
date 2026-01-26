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
            Form {
                Section("Content") {
                    TextField("Text", text: $editedText, axis: .vertical)
                        .lineLimit(3...10)
                }

                Section("Category") {
                    Picker("Category", selection: $editedCategory) {
                        ForEach(Category.allCases) { category in
                            Label(category.displayName, systemImage: category.icon)
                                .tag(category)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }

                if item.category == .task {
                    Section("Status") {
                        Toggle("Completed", isOn: Binding(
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
                    }
                }

                Section("Details") {
                    LabeledContent("Created") {
                        Text(item.createdAt ?? Date(), style: .relative)
                    }

                    if let completedAt = item.completedAt {
                        LabeledContent("Completed") {
                            Text(completedAt, style: .relative)
                        }
                    }

                    LabeledContent("Confidence") {
                        HStack {
                            Text("\(Int(item.confidence * 100))%")
                            if item.confidence < 0.7 {
                                Image(systemName: "exclamationmark.triangle")
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                }

                if let capture = item.capture, let transcription = capture.rawTranscription {
                    Section("Original Transcription") {
                        Text(transcription)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Section {
                    Button(role: .destructive) {
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete Item", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Item Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                    }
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
