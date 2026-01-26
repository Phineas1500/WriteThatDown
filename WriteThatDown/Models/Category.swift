import SwiftUI

enum Category: String, CaseIterable, Codable, Identifiable {
    case task
    case idea
    case note
    case question

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .task: return "Task"
        case .idea: return "Idea"
        case .note: return "Note"
        case .question: return "Question"
        }
    }

    var icon: String {
        switch self {
        case .task: return "checkmark.circle"
        case .idea: return "lightbulb"
        case .note: return "note.text"
        case .question: return "questionmark.circle"
        }
    }

    var filledIcon: String {
        switch self {
        case .task: return "checkmark.circle.fill"
        case .idea: return "lightbulb.fill"
        case .note: return "note.text"
        case .question: return "questionmark.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .task: return .blue
        case .idea: return .yellow
        case .note: return .gray
        case .question: return .purple
        }
    }

    var prompt: String {
        switch self {
        case .task: return "Something to do"
        case .idea: return "A thought or concept"
        case .note: return "Information to remember"
        case .question: return "Something to explore"
        }
    }
}

extension Item {
    var category: Category {
        get {
            Category(rawValue: categoryRaw ?? "note") ?? .note
        }
        set {
            categoryRaw = newValue.rawValue
        }
    }

    var isCompleted: Bool {
        completedAt != nil
    }

    var isArchived: Bool {
        archivedAt != nil
    }
}
