import AppIntents
import SwiftUI

struct StartCaptureIntent: AppIntent {
    static var title: LocalizedStringResource = "Capture Thought"
    static var description = IntentDescription("Start recording a voice note to capture your thoughts.")

    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult & OpensIntent {
        NotificationCenter.default.post(name: .startCapture, object: nil)
        return .result()
    }
}

struct QuickNoteIntent: AppIntent {
    static var title: LocalizedStringResource = "Quick Note"
    static var description = IntentDescription("Quickly save a thought as a note.")

    @Parameter(title: "Text")
    var text: String

    @MainActor
    func perform() async throws -> some IntentResult {
        let storageService = StorageService.shared
        _ = try storageService.createItem(text: text, category: .note)
        return .result()
    }
}

struct QuickTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "Add Task"
    static var description = IntentDescription("Quickly add a task to your list.")

    @Parameter(title: "Task")
    var text: String

    @MainActor
    func perform() async throws -> some IntentResult {
        let storageService = StorageService.shared
        _ = try storageService.createItem(text: text, category: .task)
        return .result()
    }
}

struct WriteThatDownShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartCaptureIntent(),
            phrases: [
                "Capture a thought with \(.applicationName)",
                "Record a voice note in \(.applicationName)",
                "Start \(.applicationName)",
                "Write that down in \(.applicationName)"
            ],
            shortTitle: "Capture Thought",
            systemImageName: "mic.circle"
        )

        AppShortcut(
            intent: QuickNoteIntent(),
            phrases: [
                "Save a note in \(.applicationName)",
                "Add a note to \(.applicationName)"
            ],
            shortTitle: "Quick Note",
            systemImageName: "note.text"
        )

        AppShortcut(
            intent: QuickTaskIntent(),
            phrases: [
                "Add a task in \(.applicationName)",
                "Create a task in \(.applicationName)"
            ],
            shortTitle: "Add Task",
            systemImageName: "checkmark.circle"
        )
    }
}

extension Notification.Name {
    static let startCapture = Notification.Name("startCapture")
}
