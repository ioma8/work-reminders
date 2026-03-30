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
                guard EventSchedule.shouldDeliverNotification(at: summary.fireDate, settings: settings, calendar: calendar) else {
                    continue
                }
                await addSummary(summary, calendar: calendar)
            }
        }

        for notification in EventSchedule.eventNotifications(for: events, settings: settings, now: now, calendar: calendar) {
            await addEventNotification(notification, now: now, calendar: calendar)
        }
    }

    func pendingNotificationSummary(calendar: Calendar) async -> String? {
        let requests = await pendingRequestPreviews().sorted { $0.0 < $1.0 }

        guard let next = requests.first else { return nil }
        return "\(next.1) at \(EventPresentation.notificationTimeLabel(for: next.0, calendar: calendar))"
    }

    func sendTestNotification() async {
        let content = UNMutableNotificationContent()
        content.title = "WorkReminders test"
        content.body = "Notifications are configured correctly."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifierPrefix + "test." + UUID().uuidString,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )

        try? await center.add(request)
    }

    private func addSummary(_ summary: HourlySummary, calendar: Calendar) async {
        let content = UNMutableNotificationContent()
        content.title = "Upcoming events"
        content.body = summaryBody(for: summary.events, calendar: calendar)
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: identifierPrefix + "summary." + String(Int(summary.fireDate.timeIntervalSince1970)),
            content: content,
            trigger: trigger(for: summary.fireDate)
        )

        try? await center.add(request)
    }

    private func addEventNotification(_ notification: EventNotification, now: Date, calendar: Calendar) async {
        let content = UNMutableNotificationContent()
        content.title = notification.event.title
        content.body = body(for: notification, calendar: calendar)
        content.sound = .default

        let timeInterval = max(1, notification.fireDate.timeIntervalSince(now))
        let request = UNNotificationRequest(
            identifier: identifierPrefix + notification.identifier,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: timeInterval, repeats: false)
        )

        try? await center.add(request)
    }

    private func summaryBody(for events: [Event], calendar: Calendar) -> String {
        let preview = events.prefix(5).map { "\(EventPresentation.notificationTimeLabel(for: $0.startDate, calendar: calendar)) \($0.title)" }
        let overflow = events.count - preview.count
        let suffix = overflow > 0 ? ["+\(overflow) more"] : []
        return (preview + suffix).joined(separator: "\n")
    }

    private func body(for notification: EventNotification, calendar: Calendar) -> String {
        let startTime = EventPresentation.notificationTimeLabel(for: notification.event.startDate, calendar: calendar)
        let locationSuffix = notification.event.location.map { " in \($0)" } ?? ""

        switch notification.kind {
        case let .preEvent(minutesBefore):
            return "Starts in \(minutesBefore) minute" + (minutesBefore == 1 ? "" : "s") + " at \(startTime)\(locationSuffix)"
        case .eventStarted:
            return "Started at \(startTime)\(locationSuffix)"
        }
    }

    private func trigger(for date: Date) -> UNCalendarNotificationTrigger {
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    private func pendingRequestPreviews() async -> [(Date, String)] {
        await withCheckedContinuation { continuation in
            center.getPendingNotificationRequests { requests in
                let previews = requests.compactMap { request -> (Date, String)? in
                    guard let fireDate = Self.triggerDate(for: request.trigger) else { return nil }
                    return (fireDate, request.content.title)
                }
                continuation.resume(returning: previews)
            }
        }
    }

    nonisolated private static func triggerDate(for trigger: UNNotificationTrigger?) -> Date? {
        if let calendarTrigger = trigger as? UNCalendarNotificationTrigger {
            return Calendar.current.date(from: calendarTrigger.dateComponents)
        }

        if let intervalTrigger = trigger as? UNTimeIntervalNotificationTrigger {
            return Date().addingTimeInterval(intervalTrigger.timeInterval)
        }

        return nil
    }
}
