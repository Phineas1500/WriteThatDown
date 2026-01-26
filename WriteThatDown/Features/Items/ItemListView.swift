import CoreData
import SwiftUI

struct ItemListView: View {
    @Environment(\.managedObjectContext) private var viewContext
    @StateObject private var storageService = StorageService.shared

    @State private var selectedCategory: Category?
    @State private var searchText = ""
    @State private var showCompleted = false
    @State private var selectedItem: Item?
    @FocusState private var isSearchFocused: Bool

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
            ZStack {
                Theme.base.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Custom header
                    VStack(spacing: 12) {
                        HStack {
                            Text("Items")
                                .font(ThemeTypography.largeTitle)
                                .foregroundStyle(Theme.red)

                            Spacer()

                            HStack(spacing: 12) {
                                filterMenu
                                completedToggle
                            }
                        }

                        // Search bar
                        HStack(spacing: 10) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.subtext0)

                            ZStack(alignment: .leading) {
                                if searchText.isEmpty && !isSearchFocused {
                                    Text("Search items")
                                        .font(ThemeTypography.body)
                                        .foregroundStyle(Theme.subtext1)
                                }
                                TextField("", text: $searchText)
                                    .font(ThemeTypography.body)
                                    .foregroundStyle(Theme.text)
                                    .focused($isSearchFocused)
                            }

                            if isSearchFocused || !searchText.isEmpty {
                                Button {
                                    searchText = ""
                                    isSearchFocused = false
                                } label: {
                                    Text("Cancel")
                                        .font(ThemeTypography.caption)
                                        .foregroundStyle(Theme.blue)
                                }
                            }
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.cornerRadiusSmall)
                                .fill(Theme.surface0)
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 16)

                    // Content
                    if filteredItems.isEmpty {
                        Spacer()
                        emptyState
                        Spacer()
                    } else {
                        itemList
                    }
                }
            }
            .onTapGesture {
                isSearchFocused = false
            }
            .navigationBarHidden(true)
            .sheet(item: $selectedItem) { item in
                ItemDetailView(item: item)
            }
        }
    }

    // MARK: - Filter Menu

    private var filterMenu: some View {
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
            HStack(spacing: 4) {
                Image(systemName: selectedCategory?.icon ?? "line.3.horizontal.decrease")
                    .font(.system(size: 14, weight: .medium))
                Text(selectedCategory?.displayName ?? "Filter")
                    .font(.system(size: 13, weight: .medium, design: .serif))
            }
            .foregroundStyle(selectedCategory != nil ? Theme.teal : Theme.subtext1)
        }
    }

    // MARK: - Completed Toggle

    private var completedToggle: some View {
        Button {
            withAnimation(.spring(response: 0.3)) {
                showCompleted.toggle()
            }
        } label: {
            Image(systemName: showCompleted ? "checkmark.circle.fill" : "checkmark.circle")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(showCompleted ? Theme.green : Theme.subtext0)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Theme.surface0.opacity(0.5))
                    .frame(width: 120, height: 120)

                Image(systemName: "tray")
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(Theme.subtext0)
            }

            VStack(spacing: 8) {
                Text("No Items")
                    .font(ThemeTypography.title2)
                    .foregroundStyle(Theme.text)

                Text(emptyStateMessage)
                    .font(ThemeTypography.subheadline)
                    .foregroundStyle(Theme.subtext0)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(40)
    }

    private var emptyStateMessage: String {
        if selectedCategory != nil || !searchText.isEmpty {
            return "Try adjusting your filters"
        } else {
            return "Capture your first thought to get started"
        }
    }

    // MARK: - Item List

    private var itemList: some View {
        ScrollView {
            LazyVStack(spacing: 24, pinnedViews: [.sectionHeaders]) {
                ForEach(groupedItems, id: \.0) { category, categoryItems in
                    Section {
                        VStack(spacing: 8) {
                            ForEach(categoryItems) { item in
                                ItemRow(item: item)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        selectedItem = item
                                    }
                                    .contextMenu {
                                        itemContextMenu(for: item)
                                    }
                            }
                        }
                    } header: {
                        sectionHeader(for: category, count: categoryItems.count)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
    }

    private func sectionHeader(for category: Category, count: Int) -> some View {
        HStack(spacing: 8) {
            Image(systemName: category.icon)
                .font(.system(size: 14, weight: .semibold))

            Text(category.displayName)
                .font(ThemeTypography.headline)

            Text("\(count)")
                .font(ThemeTypography.caption)
                .foregroundStyle(Theme.subtext0)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .background(
                    Capsule()
                        .fill(Theme.surface1)
                )

            Spacer()
        }
        .foregroundStyle(category.color)
        .padding(.vertical, 8)
        .padding(.horizontal, 4)
        .background(Theme.base)
    }

    @ViewBuilder
    private func itemContextMenu(for item: Item) -> some View {
        if item.category == .task {
            Button {
                toggleComplete(item)
            } label: {
                Label(
                    item.isCompleted ? "Mark Incomplete" : "Mark Complete",
                    systemImage: item.isCompleted ? "arrow.uturn.backward" : "checkmark"
                )
            }
        }

        Button(role: .destructive) {
            archiveItem(item)
        } label: {
            Label("Archive", systemImage: "archivebox")
        }
    }

    // MARK: - Actions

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
