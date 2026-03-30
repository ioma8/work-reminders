import Foundation
import WorkRemindersCore

@MainActor
final class AppController: ObservableObject {
    @Published private(set) var upcomingWeekEvents: [Event] = []
    @Published private(set) var lastRefreshDate: Date?
    @Published private(set) var lastErrorMessage: String?
    @Published private(set) var isRefreshing = false
    @Published private(set) var notificationsEnabled = false
    @Published private(set) var notificationGuidanceText: String?

    private let feedURL = URL(string: "https://app.raynet.cz/holly/feed/ical/b1e5bdfaa49a")!
    private let store: EventStore
    private let calendar: Calendar
    private var refreshLoopTask: Task<Void, Never>?
    private var hasStarted = false
    private var allEvents: [Event] = []

    init(calendar: Calendar = .current) {
        self.calendar = calendar
        self.store = EventStore(fileURL: Self.defaultStoreURL())

        do {
            allEvents = try store.load()
            upcomingWeekEvents = EventSchedule.upcomingEventsThisWeek(from: allEvents, now: Date(), calendar: calendar)
        } catch {
            lastErrorMessage = "Failed to load saved events: \(error.localizedDescription)"
        }
    }

    deinit {
        refreshLoopTask?.cancel()
    }

    func start() {
        guard !hasStarted else { return }
        hasStarted = true

        Task {
            await updateNotificationPermissionState()
            await refresh()
        }

        refreshLoopTask = Task {
            while !Task.isCancelled {
                let seconds = Self.secondsUntilNextHour(from: Date())
                try? await Task.sleep(for: .seconds(seconds))
                await refresh()
            }
        }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let events = try await CalendarFetcher().fetchEvents(from: feedURL)
            allEvents = events
            try store.save(events)
            applyCurrentSnapshot(events)
            lastRefreshDate = Date()
            lastErrorMessage = nil
            await NotificationScheduler().replacePendingNotifications(for: events, now: Date(), calendar: calendar)
        } catch {
            applyCurrentSnapshot(allEvents)
            lastErrorMessage = "Refresh failed: \(error.localizedDescription)"
            await NotificationScheduler().replacePendingNotifications(for: allEvents, now: Date(), calendar: calendar)
        }
    }

    func openNotificationSettings() {
        NotificationScheduler().openNotificationSettings()
    }

    private func updateNotificationPermissionState() async {
        let scheduler = NotificationScheduler()
        let initialDecision = NotificationPermissionFlow.decision(for: await scheduler.authorizationState())

        if initialDecision.shouldRequestAuthorization {
            let granted = (try? await scheduler.requestAuthorization()) ?? false
            let requestedState: NotificationPermissionState = granted ? .authorized : .denied
            applyNotificationDecision(NotificationPermissionFlow.decision(for: requestedState))
            if !granted {
                scheduler.openNotificationSettings()
            }
            return
        }

        applyNotificationDecision(initialDecision)
        if initialDecision.shouldOpenSettings {
            scheduler.openNotificationSettings()
        }
    }

    private func applyNotificationDecision(_ decision: NotificationPermissionDecision) {
        notificationsEnabled = decision.notificationsEnabled
        notificationGuidanceText = decision.guidanceText
    }

    private func applyCurrentSnapshot(_ events: [Event]) {
        upcomingWeekEvents = EventSchedule.upcomingEventsThisWeek(from: events, now: Date(), calendar: calendar)
    }

    private static func defaultStoreURL() -> URL {
        let baseDirectory = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appDirectory = baseDirectory.appendingPathComponent("WorkReminders", isDirectory: true)
        try? FileManager.default.createDirectory(at: appDirectory, withIntermediateDirectories: true)
        return appDirectory.appendingPathComponent("events.json")
    }

    private static func secondsUntilNextHour(from date: Date, calendar: Calendar = .current) -> TimeInterval {
        let nextHour = calendar.date(bySetting: .minute, value: 0, of: date)
            .flatMap { calendar.date(byAdding: .hour, value: 1, to: $0) }
        return max(1, (nextHour ?? date.addingTimeInterval(3600)).timeIntervalSince(date))
    }
}
