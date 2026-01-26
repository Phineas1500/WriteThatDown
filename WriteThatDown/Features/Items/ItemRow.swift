import CoreData
import SwiftUI

struct ItemRow: View {
    @ObservedObject var item: Item

    var body: some View {
        HStack(spacing: 12) {
            categoryIcon

            VStack(alignment: .leading, spacing: 4) {
                Text(item.text ?? "")
                    .font(.body)
                    .strikethrough(item.isCompleted)
                    .foregroundStyle(item.isCompleted ? .secondary : .primary)
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text(relativeTime)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if item.confidence < 0.7 {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }

                    if item.isCompleted {
                        Text("Completed")
                            .font(.caption2)
                            .foregroundStyle(.green)
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }

    private var categoryIcon: some View {
        Image(systemName: item.isCompleted ? item.category.filledIcon : item.category.icon)
            .font(.title2)
            .foregroundStyle(item.isCompleted ? .secondary : item.category.color)
            .frame(width: 32)
    }

    private var relativeTime: String {
        guard let createdAt = item.createdAt else { return "" }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: createdAt, relativeTo: Date())
    }
}

#Preview {
    List {
        ItemRow(item: {
            let item = Item(context: StorageService.shared.viewContext)
            item.id = UUID()
            item.text = "Buy groceries from the store"
            item.categoryRaw = "task"
            item.createdAt = Date()
            item.confidence = 0.95
            return item
        }())

        ItemRow(item: {
            let item = Item(context: StorageService.shared.viewContext)
            item.id = UUID()
            item.text = "What if we could travel through time?"
            item.categoryRaw = "idea"
            item.createdAt = Date().addingTimeInterval(-3600)
            item.confidence = 0.6
            return item
        }())

        ItemRow(item: {
            let item = Item(context: StorageService.shared.viewContext)
            item.id = UUID()
            item.text = "Meeting notes from today"
            item.categoryRaw = "note"
            item.createdAt = Date().addingTimeInterval(-86400)
            item.completedAt = Date()
            item.confidence = 1.0
            return item
        }())
    }
}
