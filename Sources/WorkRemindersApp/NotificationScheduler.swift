import AppKit
import UserNotifications
import WorkRemindersCore

@MainActor
struct NotificationScheduler {
    private let center = UNUserNotificationCenter.current()
    private let identifierPrefix = "work-reminders."

    func requestAuthorization() async throws -> Bool {
        let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
        return granted
    }

    func authorizationState() async -> NotificationPermissionState {
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return .authorized
        case .denied:
            return .denied
        case .notDetermined:
            return .notDetermined
        @unknown default:
            return .denied
        }
    }

    func openNotificationSettings() {
        let notificationPaneURL = URL(string: "x-apple.systempreferences:com.apple.preference.notifications")!
        if !NSWorkspace.shared.open(notificationPaneURL) {
            NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: "/System/Applications/System Settings.app"), configuration: .init())
        }
    }

    func replacePendingNotifications(for events: [Event], settings: AppSettings, now: Date, calendar: Calendar) async {
        center.removeAllPendingNotificationRequests()

        if settings.hourlySummaryEnabled {
            for summary in EventSchedule.hourlySummaries(from: events, now: now, calendar: calendar) {
                await addSummary(summary)
            }
        }

        if settings.eventRemindersEnabled {
            for event in events {
                for reminderDate in EventSchedule.reminderDates(for: event, now: now, minutesBefore: settings.reminderMinutesBefore) {
                    await addReminder(for: event, fireDate: reminderDate)
                }
            }
        }
    }

    private func addSummary(_ summary: HourlySummary) async {
        let content = UNMutableNotificationContent()
        content.title = "Upcoming events"
        content.body = summaryBody(for: summary.events)
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifierPrefix + "summary." + String(Int(summary.fireDate.timeIntervalSince1970)),
            content: content,
            trigger: trigger(for: summary.fireDate)
        )

        try? await center.add(request)
    }

    private func addReminder(for event: Event, fireDate: Date) async {
        let minutesBefore = max(1, Int(event.startDate.timeIntervalSince(fireDate) / 60))
        let content = UNMutableNotificationContent()
        content.title = event.title
        content.body = "Starts in \(minutesBefore) minute" + (minutesBefore == 1 ? "" : "s")
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifierPrefix + "reminder." + event.id + "." + String(Int(fireDate.timeIntervalSince1970)),
            content: content,
            trigger: trigger(for: fireDate)
        )

        try? await center.add(request)
    }

    private func summaryBody(for events: [Event]) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none

        let preview = events.prefix(5).map { "\(formatter.string(from: $0.startDate)) \($0.title)" }
        let overflow = events.count - preview.count
        let suffix = overflow > 0 ? ["+\(overflow) more"] : []
        return (preview + suffix).joined(separator: "\n")
    }

    private func trigger(for date: Date) -> UNCalendarNotificationTrigger {
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }
}
