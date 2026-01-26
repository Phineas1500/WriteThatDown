import Combine
import CoreData
import Foundation

@MainActor
final class StorageService: ObservableObject {
    static let shared = StorageService()

    let container: NSPersistentContainer

    var viewContext: NSManagedObjectContext {
        container.viewContext
    }

    private init() {
        container = NSPersistentContainer(name: "WriteThatDown")

        container.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Failed to load Core Data stack: \(error)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    // MARK: - Save

    func save() throws {
        guard viewContext.hasChanges else { return }
        try viewContext.save()
    }

    // MARK: - Capture Operations

    func createCapture(audioURL: String? = nil, rawTranscription: String? = nil) throws -> Capture {
        let capture = Capture(context: viewContext)
        capture.id = UUID()
        capture.createdAt = Date()
        capture.audioURL = audioURL
        capture.rawTranscription = rawTranscription
        try save()
        return capture
    }

    func fetchCaptures(limit: Int? = nil) throws -> [Capture] {
        let request = Capture.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \Capture.createdAt, ascending: false)]
        if let limit = limit {
            request.fetchLimit = limit
        }
        return try viewContext.fetch(request)
    }

    func deleteCapture(_ capture: Capture) throws {
        viewContext.delete(capture)
        try save()
    }

    // MARK: - Item Operations

    func createItem(
        text: String,
        category: Category,
        confidence: Double = 1.0,
        capture: Capture? = nil
    ) throws -> Item {
        let item = Item(context: viewContext)
        item.id = UUID()
        item.text = text
        item.categoryRaw = category.rawValue
        item.confidence = confidence
        item.createdAt = Date()
        item.capture = capture
        try save()
        return item
    }

    func createItems(from parsedItems: [ParsedItem], capture: Capture? = nil) throws -> [Item] {
        var items: [Item] = []
        for parsed in parsedItems {
            let item = Item(context: viewContext)
            item.id = parsed.id
            item.text = parsed.text
            item.categoryRaw = parsed.category.rawValue
            item.confidence = parsed.confidence
            item.createdAt = Date()
            item.capture = capture
            items.append(item)
        }
        try save()
        return items
    }

    func fetchItems(
        category: Category? = nil,
        includeCompleted: Bool = false,
        includeArchived: Bool = false,
        searchText: String? = nil
    ) throws -> [Item] {
        let request = Item.fetchRequest()
        var predicates: [NSPredicate] = []

        if let category = category {
            predicates.append(NSPredicate(format: "categoryRaw == %@", category.rawValue))
        }

        if !includeCompleted {
            predicates.append(NSPredicate(format: "completedAt == nil"))
        }

        if !includeArchived {
            predicates.append(NSPredicate(format: "archivedAt == nil"))
        }

        if let searchText = searchText, !searchText.isEmpty {
            predicates.append(NSPredicate(format: "text CONTAINS[cd] %@", searchText))
        }

        if !predicates.isEmpty {
            request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)
        }

        request.sortDescriptors = [NSSortDescriptor(keyPath: \Item.createdAt, ascending: false)]

        return try viewContext.fetch(request)
    }

    func fetchActiveItems() throws -> [Item] {
        try fetchItems(includeCompleted: false, includeArchived: false)
    }

    func fetchPendingTasks() throws -> [Item] {
        try fetchItems(category: .task, includeCompleted: false, includeArchived: false)
    }

    func updateItem(_ item: Item, text: String? = nil, category: Category? = nil) throws {
        if let text = text {
            item.text = text
        }
        if let category = category {
            item.categoryRaw = category.rawValue
        }
        try save()
    }

    func completeItem(_ item: Item) throws {
        item.completedAt = Date()
        try save()
    }

    func uncompleteItem(_ item: Item) throws {
        item.completedAt = nil
        try save()
    }

    func archiveItem(_ item: Item) throws {
        item.archivedAt = Date()
        try save()
    }

    func unarchiveItem(_ item: Item) throws {
        item.archivedAt = nil
        try save()
    }

    func deleteItem(_ item: Item) throws {
        viewContext.delete(item)
        try save()
    }

    // MARK: - Statistics

    func itemCount(category: Category? = nil, includeCompleted: Bool = false) throws -> Int {
        let request = Item.fetchRequest()
        var predicates: [NSPredicate] = [
            NSPredicate(format: "archivedAt == nil")
        ]

        if let category = category {
            predicates.append(NSPredicate(format: "categoryRaw == %@", category.rawValue))
        }

        if !includeCompleted {
            predicates.append(NSPredicate(format: "completedAt == nil"))
        }

        request.predicate = NSCompoundPredicate(andPredicateWithSubpredicates: predicates)

        return try viewContext.count(for: request)
    }
}
