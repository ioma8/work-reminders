import Foundation
import WorkRemindersCore

@MainActor
final class AppController: ObservableObject {
    @Published private(set) var upcomingWeekEvents: [Event] = []
    @Published private(set) var lastRefreshDate: Date?
    @Published private(set) var nextRefreshDate: Date?
    @Published private(set) var lastErrorMessage: String?
    @Published private(set) var isRefreshing = false
    @Published private(set) var notificationsEnabled = false
    @Published private(set) var notificationGuidanceText: String?
    @Published private(set) var nextPendingNotificationSummary: String?
    @Published private(set) var settings: AppSettings

    private let settingsStore = AppSettingsStore()
    private let store: EventStore
    private let calendar: Calendar
    private lazy var settingsWindowController = SettingsWindowController(appController: self)
    private var refreshLoopTask: Task<Void, Never>?
    private var hasStarted = false
    private var allEvents: [Event] = []

    init(calendar: Calendar = .current) {
        self.calendar = calendar
        self.store = EventStore(fileURL: Self.defaultStoreURL())
        self.settings = (try? settingsStore.load()) ?? .default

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
            updateNextRefreshDate()
            if settings.feedURLString.isEmpty {
                openSettingsWindow()
            } else {
                await refresh()
            }
        }

        refreshLoopTask = Task {
            while !Task.isCancelled {
                let seconds = Self.secondsUntilNextHour(from: Date())
                updateNextRefreshDate()
                try? await Task.sleep(for: .seconds(seconds))
                await refresh()
            }
        }
    }

    func refresh() async {
        guard !isRefreshing else { return }
        guard !settings.feedURLString.isEmpty else {
            lastErrorMessage = nil
            openSettingsWindow()
            return
        }
        isRefreshing = true
        defer { isRefreshing = false }

        do {
            let events = try await CalendarFetcher().fetchEvents(from: try validatedFeedURL())
            allEvents = events
            try store.save(events)
            applyCurrentSnapshot(events)
            lastRefreshDate = Date()
            updateNextRefreshDate()
            lastErrorMessage = nil
            await NotificationScheduler().replacePendingNotifications(for: events, settings: settings, now: Date(), calendar: calendar)
            await refreshNotificationStatus()
        } catch {
            applyCurrentSnapshot(allEvents)
            lastErrorMessage = "Refresh failed: \(error.localizedDescription)"
            await NotificationScheduler().replacePendingNotifications(for: allEvents, settings: settings, now: Date(), calendar: calendar)
            await refreshNotificationStatus()
        }
    }

    func saveSettings(_ newSettings: AppSettings) async throws {
        let normalized = newSettings.normalized()
        if !normalized.feedURLString.isEmpty {
            _ = try Self.validatedFeedURL(from: normalized.feedURLString)
        }

        if normalized.launchAtLogin != settings.launchAtLogin {
            try LaunchAtLoginManager().setEnabled(normalized.launchAtLogin)
        }

        try settingsStore.save(normalized)

        let oldURL = settings.feedURLString
        settings = normalized
        await NotificationScheduler().replacePendingNotifications(for: allEvents, settings: settings, now: Date(), calendar: calendar)
        await refreshNotificationStatus()

        if normalized.feedURLString != oldURL {
            await refresh()
        }
    }

    func sendTestNotification() async {
        await NotificationScheduler().sendTestNotification()
        await refreshNotificationStatus()
    }

    func validateFeed(urlString: String) async throws -> String {
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        let url = try Self.validatedFeedURL(from: trimmed)
        let events = try await CalendarFetcher().fetchEvents(from: url)
        return "Feed is valid. Loaded \(events.count) event" + (events.count == 1 ? "" : "s") + "."
    }

    func exportSettings(_ settings: AppSettings, to url: URL) throws {
        let data = try JSONEncoder().encode(settings.normalized())
        try data.write(to: url, options: .atomic)
    }

    func importSettings(from url: URL) throws -> AppSettings {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(AppSettings.self, from: data).normalized()
    }

    func openSettingsWindow() {
        settingsWindowController.show()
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

    private func refreshNotificationStatus() async {
        nextPendingNotificationSummary = await NotificationScheduler().pendingNotificationSummary(calendar: calendar)
    }

    private func updateNextRefreshDate() {
        nextRefreshDate = Date().addingTimeInterval(Self.secondsUntilNextHour(from: Date(), calendar: calendar))
    }

    private func validatedFeedURL() throws -> URL {
        try Self.validatedFeedURL(from: settings.feedURLString)
    }

    private static func validatedFeedURL(from string: String) throws -> URL {
        guard
            let url = URL(string: string),
            let scheme = url.scheme?.lowercased(),
            ["http", "https"].contains(scheme)
        else {
            throw SettingsValidationError.invalidFeedURL
        }

        return url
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

enum SettingsValidationError: LocalizedError {
    case invalidFeedURL

    var errorDescription: String? {
        switch self {
        case .invalidFeedURL:
            return "Enter a valid http or https iCal URL."
        }
    }
}
