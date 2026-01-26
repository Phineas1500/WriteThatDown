import Combine
import Foundation
import UserNotifications

@MainActor
final class NotificationService: ObservableObject {
    static let shared = NotificationService()

    @Published private(set) var isAuthorized = false
    @Published var digestEnabled: Bool {
        didSet {
            UserDefaults.standard.set(digestEnabled, forKey: "digestEnabled")
            if digestEnabled {
                scheduleDigestNotification()
            } else {
                cancelDigestNotification()
            }
        }
    }
    @Published var digestTime: Date {
        didSet {
            UserDefaults.standard.set(digestTime, forKey: "digestTime")
            if digestEnabled {
                scheduleDigestNotification()
            }
        }
    }

    private let digestIdentifier = "daily-digest"
    private let notificationCenter = UNUserNotificationCenter.current()

    private init() {
        self.digestEnabled = UserDefaults.standard.bool(forKey: "digestEnabled")

        if let savedTime = UserDefaults.standard.object(forKey: "digestTime") as? Date {
            self.digestTime = savedTime
        } else {
            var components = DateComponents()
            components.hour = 9
            components.minute = 0
            self.digestTime = Calendar.current.date(from: components) ?? Date()
        }

        Task {
            await checkAuthorization()
        }
    }

    func requestAuthorization() async -> Bool {
        do {
            let granted = try await notificationCenter.requestAuthorization(options: [.alert, .badge, .sound])
            isAuthorized = granted
            return granted
        } catch {
            print("Notification authorization error: \(error)")
            return false
        }
    }

    func checkAuthorization() async {
        let settings = await notificationCenter.notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized
    }

    func scheduleDigestNotification() {
        cancelDigestNotification()

        guard digestEnabled else { return }

        let content = UNMutableNotificationContent()
        content.title = "Daily Digest"
        content.body = "Review your captured thoughts and tasks for today."
        content.sound = .default

        let calendar = Calendar.current
        var dateComponents = calendar.dateComponents([.hour, .minute], from: digestTime)
        dateComponents.second = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: digestIdentifier, content: content, trigger: trigger)

        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error)")
            }
        }
    }

    func cancelDigestNotification() {
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [digestIdentifier])
    }

    func sendTestNotification() async {
        let content = UNMutableNotificationContent()
        content.title = "Test Notification"
        content.body = "Your daily digest notifications are working."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        let request = UNNotificationRequest(identifier: "test", content: content, trigger: trigger)

        do {
            try await notificationCenter.add(request)
        } catch {
            print("Failed to send test notification: \(error)")
        }
    }

    func generateDigestContent() async -> String {
        do {
            let taskCount = try StorageService.shared.itemCount(category: .task)
            let ideaCount = try StorageService.shared.itemCount(category: .idea)
            let noteCount = try StorageService.shared.itemCount(category: .note)
            let questionCount = try StorageService.shared.itemCount(category: .question)

            var parts: [String] = []

            if taskCount > 0 {
                parts.append("\(taskCount) task\(taskCount == 1 ? "" : "s")")
            }
            if ideaCount > 0 {
                parts.append("\(ideaCount) idea\(ideaCount == 1 ? "" : "s")")
            }
            if noteCount > 0 {
                parts.append("\(noteCount) note\(noteCount == 1 ? "" : "s")")
            }
            if questionCount > 0 {
                parts.append("\(questionCount) question\(questionCount == 1 ? "" : "s")")
            }

            if parts.isEmpty {
                return "No pending items. Great job!"
            } else {
                return "You have \(parts.joined(separator: ", ")) to review."
            }
        } catch {
            return "Check your captured thoughts."
        }
    }
}
