import CoreData
import SwiftUI

struct ItemRow: View {
    @ObservedObject var item: Item

    var body: some View {
        HStack(spacing: 14) {
            // Category indicator
            ZStack {
                Circle()
                    .fill(item.category.color.opacity(0.15))
                    .frame(width: 44, height: 44)

                Image(systemName: item.isCompleted ? item.category.filledIcon : item.category.icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(item.isCompleted ? Theme.overlay0 : item.category.color)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(item.text ?? "")
                    .font(ThemeTypography.body)
                    .strikethrough(item.isCompleted, color: Theme.overlay0)
                    .foregroundStyle(item.isCompleted ? Theme.subtext0 : Theme.text)
                    .lineLimit(2)

                HStack(spacing: 10) {
                    // Relative time
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 10))
                        Text(relativeTime)
                            .font(ThemeTypography.caption2)
                    }
                    .foregroundStyle(Theme.subtext0)

                    // Low confidence warning
                    if item.confidence < 0.7 {
                        HStack(spacing: 3) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 9))
                            Text("Low confidence")
                                .font(ThemeTypography.caption2)
                        }
                        .foregroundStyle(Theme.yellow)
                    }

                    // Completed badge
                    if item.isCompleted {
                        HStack(spacing: 3) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 9))
                            Text("Done")
                                .font(ThemeTypography.caption2)
                        }
                        .foregroundStyle(Theme.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Theme.green.opacity(0.15))
                        )
                    }
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.overlay0)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 14)
        .background(
            RoundedRectangle(cornerRadius: Theme.cornerRadiusMedium)
                .fill(Theme.surface0.opacity(0.6))
        )
        .contentShape(Rectangle())
    }

    private var relativeTime: String {
        guard let createdAt = item.createdAt else { return "" }

        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: createdAt, relativeTo: Date())
    }
}

#Preview {
    ZStack {
        Theme.base.ignoresSafeArea()

        VStack(spacing: 8) {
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
        .padding()
    }
}
