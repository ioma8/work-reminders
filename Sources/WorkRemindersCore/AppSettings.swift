import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public let feedURLString: String
    public let hourlySummaryEnabled: Bool
    public let eventRemindersEnabled: Bool
    public let reminderMinutesBefore: [Int]
    public let eventStartedReminderEnabled: Bool
    public let quietHoursEnabled: Bool
    public let quietHoursStartMinutes: Int
    public let quietHoursEndMinutes: Int
    public let workdaysOnly: Bool
    public let launchAtLogin: Bool

    public init(
        feedURLString: String,
        hourlySummaryEnabled: Bool,
        eventRemindersEnabled: Bool,
        reminderMinutesBefore: [Int],
        eventStartedReminderEnabled: Bool,
        quietHoursEnabled: Bool,
        quietHoursStartMinutes: Int,
        quietHoursEndMinutes: Int,
        workdaysOnly: Bool,
        launchAtLogin: Bool
    ) {
        self.feedURLString = feedURLString
        self.hourlySummaryEnabled = hourlySummaryEnabled
        self.eventRemindersEnabled = eventRemindersEnabled
        self.reminderMinutesBefore = reminderMinutesBefore
        self.eventStartedReminderEnabled = eventStartedReminderEnabled
        self.quietHoursEnabled = quietHoursEnabled
        self.quietHoursStartMinutes = quietHoursStartMinutes
        self.quietHoursEndMinutes = quietHoursEndMinutes
        self.workdaysOnly = workdaysOnly
        self.launchAtLogin = launchAtLogin
    }

    public func normalized() -> AppSettings {
        let normalizedMinutes = Array(Set(reminderMinutesBefore.filter { $0 > 0 })).sorted(by: >)
        return AppSettings(
            feedURLString: feedURLString.trimmingCharacters(in: .whitespacesAndNewlines),
            hourlySummaryEnabled: hourlySummaryEnabled,
            eventRemindersEnabled: eventRemindersEnabled,
            reminderMinutesBefore: normalizedMinutes,
            eventStartedReminderEnabled: eventStartedReminderEnabled,
            quietHoursEnabled: quietHoursEnabled,
            quietHoursStartMinutes: quietHoursStartMinutes.clamped(to: 0 ... 1_439),
            quietHoursEndMinutes: quietHoursEndMinutes.clamped(to: 0 ... 1_439),
            workdaysOnly: workdaysOnly,
            launchAtLogin: launchAtLogin
        )
    }

    public static let `default` = AppSettings(
        feedURLString: "",
        hourlySummaryEnabled: true,
        eventRemindersEnabled: true,
        reminderMinutesBefore: [5, 1],
        eventStartedReminderEnabled: true,
        quietHoursEnabled: false,
        quietHoursStartMinutes: 22 * 60,
        quietHoursEndMinutes: 7 * 60,
        workdaysOnly: false,
        launchAtLogin: false
    )
}

public struct AppSettingsStore {
    private let userDefaults: UserDefaults
    private let key: String

    public init(userDefaults: UserDefaults = .standard, key: String = "work_reminders.app_settings") {
        self.userDefaults = userDefaults
        self.key = key
    }

    public func load() throws -> AppSettings {
        guard let data = userDefaults.data(forKey: key) else {
            return .default
        }

        return try JSONDecoder().decode(AppSettings.self, from: data).normalized()
    }

    public func save(_ settings: AppSettings) throws {
        let data = try JSONEncoder().encode(settings.normalized())
        userDefaults.set(data, forKey: key)
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
