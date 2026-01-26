import SwiftUI

struct ResultView: View {
    let items: [ParsedItem]
    let transcription: String
    let onSave: ([ParsedItem]) -> Void
    let onDiscard: () -> Void

    @State private var selectedItems: Set<UUID>
    @State private var editingItem: ParsedItem?
    @State private var showTranscription = false

    init(
        items: [ParsedItem],
        transcription: String,
        onSave: @escaping ([ParsedItem]) -> Void,
        onDiscard: @escaping () -> Void
    ) {
        self.items = items
        self.transcription = transcription
        self.onSave = onSave
        self.onDiscard = onDiscard
        self._selectedItems = State(initialValue: Set(items.map { $0.id }))
    }

    var body: some View {
        VStack(spacing: 20) {
            if items.isEmpty {
                emptyState
            } else {
                itemsList
            }

            actionButtons
        }
        .sheet(item: $editingItem) { item in
            EditParsedItemView(item: item) { updatedItem in
                // Handle item update
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("No items detected")
                .font(.headline)

            if !transcription.isEmpty {
                Text("Transcription: \"\(transcription)\"")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .padding()
    }

    private var itemsList: some View {
        VStack(spacing: 12) {
            HStack {
                Text("\(items.count) item\(items.count == 1 ? "" : "s") found")
                    .font(.headline)

                Spacer()

                Button {
                    showTranscription.toggle()
                } label: {
                    Image(systemName: showTranscription ? "text.bubble.fill" : "text.bubble")
                }
            }
            .padding(.horizontal)

            if showTranscription && !transcription.isEmpty {
                Text(transcription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding()
                    .background(.ultraThinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .padding(.horizontal)
            }

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(items) { item in
                        ParsedItemRow(
                            item: item,
                            isSelected: selectedItems.contains(item.id),
                            onToggle: {
                                toggleSelection(item.id)
                            },
                            onEdit: {
                                editingItem = item
                            }
                        )
                    }
                }
                .padding(.horizontal)
            }
            .frame(maxHeight: 300)
        }
    }

    private var actionButtons: some View {
        HStack(spacing: 16) {
            Button(role: .destructive) {
                onDiscard()
            } label: {
                Text("Discard")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Button {
                let selected = items.filter { selectedItems.contains($0.id) }
                onSave(selected)
            } label: {
                Text("Save \(selectedItems.count)")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(selectedItems.isEmpty)
        }
        .padding(.horizontal)
    }

    private func toggleSelection(_ id: UUID) {
        if selectedItems.contains(id) {
            selectedItems.remove(id)
        } else {
            selectedItems.insert(id)
        }
    }
}

struct ParsedItemRow: View {
    let item: ParsedItem
    let isSelected: Bool
    let onToggle: () -> Void
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button {
                onToggle()
            } label: {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? .blue : .secondary)
                    .font(.title2)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(item.text)
                    .font(.body)
                    .strikethrough(!isSelected, color: .secondary)
                    .foregroundStyle(isSelected ? .primary : .secondary)

                HStack(spacing: 8) {
                    Label(item.category.displayName, systemImage: item.category.icon)
                        .font(.caption)
                        .foregroundStyle(item.category.color)

                    if item.isLowConfidence {
                        Label("Low confidence", systemImage: "exclamationmark.triangle")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()

            Button {
                onEdit()
            } label: {
                Image(systemName: "pencil.circle")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct EditParsedItemView: View {
    @Environment(\.dismiss) private var dismiss

    let item: ParsedItem
    let onSave: (ParsedItem) -> Void

    @State private var text: String
    @State private var category: Category

    init(item: ParsedItem, onSave: @escaping (ParsedItem) -> Void) {
        self.item = item
        self.onSave = onSave
        self._text = State(initialValue: item.text)
        self._category = State(initialValue: item.category)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Text") {
                    TextField("Item text", text: $text, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Category") {
                    Picker("Category", selection: $category) {
                        ForEach(Category.allCases) { cat in
                            Label(cat.displayName, systemImage: cat.icon)
                                .tag(cat)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
            .navigationTitle("Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        let updated = ParsedItem(
                            id: item.id,
                            text: text,
                            category: category,
                            confidence: 1.0
                        )
                        onSave(updated)
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

#Preview {
    ResultView(
        items: [
            ParsedItem(text: "Buy groceries", category: .task, confidence: 0.95),
            ParsedItem(text: "What if we built a spaceship?", category: .idea, confidence: 0.8),
            ParsedItem(text: "Meeting at 3pm", category: .note, confidence: 0.6)
        ],
        transcription: "I need to buy groceries. What if we built a spaceship? Also remember meeting at 3pm.",
        onSave: { _ in },
        onDiscard: { }
    )
}
