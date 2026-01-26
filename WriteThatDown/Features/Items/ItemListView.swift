import SwiftUI
import CoreData

struct ItemListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var storageService = StorageService.shared

    @State private var selectedCategory: Category?
    @State private var searchText = ""
    @State private var showCompleted = false
    @State private var selectedItem: Item?

    @FetchRequest private var items: FetchedResults<Item>

    init() {
        _items = FetchRequest(
            sortDescriptors: [NSSortDescriptor(keyPath: \Item.createdAt, ascending: false)],
            predicate: NSPredicate(format: "archivedAt == nil"),
            animation: .default
        )
    }

    private var filteredItems: [Item] {
        items.filter { item in
            if let category = selectedCategory, item.category != category {
                return false
            }

            if !showCompleted && item.isCompleted {
                return false
            }

            if !searchText.isEmpty {
                return item.text?.localizedCaseInsensitiveContains(searchText) ?? false
            }

            return true
        }
    }

    private var groupedItems: [(Category, [Item])] {
        let grouped = Dictionary(grouping: filteredItems) { $0.category }
        return Category.allCases.compactMap { category in
            guard let items = grouped[category], !items.isEmpty else { return nil }
            return (category, items)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if filteredItems.isEmpty {
                    emptyState
                } else {
                    itemList
                }
            }
            .navigationTitle("Items")
            .searchable(text: $searchText, prompt: "Search items")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            selectedCategory = nil
                        } label: {
                            Label("All", systemImage: selectedCategory == nil ? "checkmark" : "")
                        }

                        Divider()

                        ForEach(Category.allCases) { category in
                            Button {
                                selectedCategory = category
                            } label: {
                                Label(
                                    category.displayName,
                                    systemImage: selectedCategory == category ? "checkmark" : category.icon
                                )
                            }
                        }
                    } label: {
                        Label(
                            selectedCategory?.displayName ?? "Filter",
                            systemImage: selectedCategory?.icon ?? "line.3.horizontal.decrease.circle"
                        )
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Toggle(isOn: $showCompleted) {
                        Label("Show Completed", systemImage: showCompleted ? "checkmark.circle.fill" : "checkmark.circle")
                    }
                }
            }
            .sheet(item: $selectedItem) { item in
                ItemDetailView(item: item)
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Items", systemImage: "tray")
        } description: {
            if selectedCategory != nil || !searchText.isEmpty {
                Text("Try adjusting your filters")
            } else {
                Text("Capture your first thought to get started")
            }
        }
    }

    private var itemList: some View {
        List {
            ForEach(groupedItems, id: \.0) { category, categoryItems in
                Section {
                    ForEach(categoryItems) { item in
                        ItemRow(item: item)
                            .swipeActions(edge: .leading) {
                                if item.category == .task {
                                    Button {
                                        toggleComplete(item)
                                    } label: {
                                        Label(
                                            item.isCompleted ? "Uncomplete" : "Complete",
                                            systemImage: item.isCompleted ? "arrow.uturn.backward" : "checkmark"
                                        )
                                    }
                                    .tint(item.isCompleted ? .orange : .green)
                                }
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    archiveItem(item)
                                } label: {
                                    Label("Archive", systemImage: "archivebox")
                                }
                            }
                            .onTapGesture {
                                selectedItem = item
                            }
                    }
                } header: {
                    Label(category.displayName, systemImage: category.icon)
                        .foregroundStyle(category.color)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func toggleComplete(_ item: Item) {
        do {
            if item.isCompleted {
                try storageService.uncompleteItem(item)
            } else {
                try storageService.completeItem(item)
            }
        } catch {
            print("Failed to toggle complete: \(error)")
        }
    }

    private func archiveItem(_ item: Item) {
        do {
            try storageService.archiveItem(item)
        } catch {
            print("Failed to archive: \(error)")
        }
    }
}

#Preview {
    ItemListView()
        .environment(\.managedObjectContext, StorageService.shared.viewContext)
}
