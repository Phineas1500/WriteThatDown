import SwiftUI

struct ResultView: View {
    let items: [ParsedItem]
    let transcription: String
    let onSave: ([ParsedItem]) -> Void
    let onDiscard: () -> Void

    @State private var selectedItems: Set<UUID>
    @State private var editingItem: ParsedItem?
    @State private var showTranscription = false
    @State private var appearAnimation = false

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
        VStack(spacing: 24) {
            if items.isEmpty {
                emptyState
            } else {
                itemsList
            }

            actionButtons
        }
        .opacity(appearAnimation ? 1 : 0)
        .offset(y: appearAnimation ? 0 : 10)
        .onAppear {
            withAnimation(.easeOut(duration: 0.4)) {
                appearAnimation = true
            }
        }
        .sheet(item: $editingItem) { item in
            EditParsedItemView(item: item) { updatedItem in
                // Handle item update
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Theme.surface0.opacity(0.5))
                    .frame(width: 100, height: 100)

                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(Theme.subtext0)
            }

            VStack(spacing: 8) {
                Text("No items detected")
                    .font(ThemeTypography.headline)
                    .foregroundStyle(Theme.text)

                if !transcription.isEmpty {
                    Text("\"\(transcription)\"")
                        .font(ThemeTypography.caption)
                        .italic()
                        .foregroundStyle(Theme.subtext0)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
            }
        }
        .themedCard(padding: 32, cornerRadius: Theme.cornerRadiusLarge)
    }

    private var itemsList: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(items.count) item\(items.count == 1 ? "" : "s") found")
                        .font(ThemeTypography.headline)
                        .foregroundStyle(Theme.peach)

                    Text("\(selectedItems.count) selected")
                        .font(ThemeTypography.caption)
                        .foregroundStyle(Theme.subtext0)
                }

                Spacer()

                Button {
                    showTranscription.toggle()
                } label: {
                    Image(systemName: showTranscription ? "text.bubble.fill" : "text.bubble")
                        .font(.system(size: 18))
                        .foregroundStyle(Theme.blue)
                        .padding(8)
                        .background(
                            Circle()
                                .fill(Theme.blue.opacity(0.1))
                        )
                }
            }

            // Transcription (if shown)
            if showTranscription && !transcription.isEmpty {
                Text(transcription)
                    .font(ThemeTypography.caption)
                    .foregroundStyle(Theme.subtext1)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                            .fill(Theme.mantle)
                    )
            }

            // Items list
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                        ParsedItemRow(
                            item: item,
                            isSelected: selectedItems.contains(item.id),
                            onToggle: {
                                withAnimation(.spring(response: 0.3)) {
                                    toggleSelection(item.id)
                                }
                            },
                            onEdit: {
                                editingItem = item
                            }
                        )
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .offset(y: 10)),
                            removal: .opacity
                        ))
                    }
                }
            }
            .frame(maxHeight: 280)
        }
        .themedCard(padding: 20, cornerRadius: Theme.cornerRadiusLarge)
    }

    private var actionButtons: some View {
        HStack(spacing: 12) {
            // Discard button
            Button {
                onDiscard()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Discard")
                        .font(ThemeTypography.headline)
                }
                .foregroundStyle(Theme.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                        .stroke(Theme.red, lineWidth: 2)
                )
            }

            // Save button
            Button {
                let selected = items.filter { selectedItems.contains($0.id) }
                onSave(selected)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Save \(selectedItems.count)")
                        .font(ThemeTypography.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                        .fill(selectedItems.isEmpty ? AnyShapeStyle(Theme.surface2) : AnyShapeStyle(LinearGradient(
                            colors: [Theme.teal, Theme.green],
                            startPoint: .leading,
                            endPoint: .trailing
                        )))
                )
                .shadow(color: selectedItems.isEmpty ? .clear : Theme.teal.opacity(0.3), radius: 8, x: 0, y: 4)
            }
            .disabled(selectedItems.isEmpty)
        }
    }

    private func toggleSelection(_ id: UUID) {
        if selectedItems.contains(id) {
            selectedItems.remove(id)
        } else {
            selectedItems.insert(id)
        }
    }
}

// MARK: - Parsed Item Row

struct ParsedItemRow: View {
    let item: ParsedItem
    let isSelected: Bool
    let onToggle: () -> Void
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            // Selection indicator
            Button {
                onToggle()
            } label: {
                ZStack {
                    Circle()
                        .stroke(isSelected ? item.category.color : Theme.surface2, lineWidth: 2)
                        .frame(width: 26, height: 26)

                    if isSelected {
                        Circle()
                            .fill(item.category.color)
                            .frame(width: 18, height: 18)

                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
            }
            .buttonStyle(.plain)

            // Content
            VStack(alignment: .leading, spacing: 6) {
                Text(item.text)
                    .font(ThemeTypography.body)
                    .foregroundStyle(isSelected ? Theme.text : Theme.subtext0)
                    .strikethrough(!isSelected, color: Theme.overlay0)
                    .lineLimit(2)

                HStack(spacing: 10) {
                    // Category badge
                    HStack(spacing: 4) {
                        Image(systemName: item.category.icon)
                            .font(.system(size: 10, weight: .medium))
                        Text(item.category.displayName)
                            .font(ThemeTypography.caption2)
                    }
                    .foregroundStyle(item.category.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(item.category.color.opacity(0.15))
                    )

                    // Confidence warning
                    if item.isLowConfidence {
                        HStack(spacing: 3) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 9))
                            Text("Low confidence")
                                .font(ThemeTypography.caption2)
                        }
                        .foregroundStyle(Theme.yellow)
                    }
                }
            }

            Spacer()

            // Edit button
            Button {
                onEdit()
            } label: {
                Image(systemName: "pencil")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Theme.blue)
                    .padding(8)
                    .background(
                        Circle()
                            .fill(Theme.blue.opacity(0.1))
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                .fill(isSelected ? Theme.surface0.opacity(0.8) : Theme.surface1.opacity(0.5))
        )
    }
}

// MARK: - Edit Parsed Item View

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
            ZStack {
                Theme.base.ignoresSafeArea()

                VStack(spacing: 24) {
                    // Text input
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Text")
                            .font(ThemeTypography.caption)
                            .foregroundStyle(Theme.subtext0)

                        TextField("Item text", text: $text, axis: .vertical)
                            .font(ThemeTypography.body)
                            .foregroundStyle(Theme.text)
                            .lineLimit(3...6)
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                                    .fill(Theme.surface0)
                            )
                    }

                    // Category picker
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Category")
                            .font(ThemeTypography.caption)
                            .foregroundStyle(Theme.subtext0)

                        HStack(spacing: 10) {
                            ForEach(Category.allCases) { cat in
                                CategoryButton(
                                    category: cat,
                                    isSelected: category == cat
                                ) {
                                    withAnimation(.spring(response: 0.3)) {
                                        category = cat
                                    }
                                }
                            }
                        }
                    }

                    Spacer()
                }
                .padding(24)
            }
            .navigationTitle("Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(Theme.subtext0)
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
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.teal)
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
        .presentationBackground(Theme.base)
    }
}

struct CategoryButton: View {
    let category: Category
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: category.icon)
                    .font(.system(size: 20, weight: .medium))

                Text(category.displayName)
                    .font(ThemeTypography.caption2)
            }
            .foregroundStyle(isSelected ? .white : category.color)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                    .fill(isSelected ? category.color : category.color.opacity(0.15))
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ZStack {
        Theme.base.ignoresSafeArea()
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
        .padding()
    }
}
