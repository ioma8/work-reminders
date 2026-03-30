import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public let feedURLString: String
    public let hourlySummaryEnabled: Bool
    public let eventRemindersEnabled: Bool
    public let reminderMinutesBefore: [Int]

    public init(
        feedURLString: String,
        hourlySummaryEnabled: Bool,
        eventRemindersEnabled: Bool,
        reminderMinutesBefore: [Int]
    ) {
        self.feedURLString = feedURLString
        self.hourlySummaryEnabled = hourlySummaryEnabled
        self.eventRemindersEnabled = eventRemindersEnabled
        self.reminderMinutesBefore = reminderMinutesBefore
    }

    public func normalized() -> AppSettings {
        let normalizedMinutes = Array(Set(reminderMinutesBefore.filter { $0 > 0 })).sorted(by: >)
        return AppSettings(
            feedURLString: feedURLString.trimmingCharacters(in: .whitespacesAndNewlines),
            hourlySummaryEnabled: hourlySummaryEnabled,
            eventRemindersEnabled: eventRemindersEnabled,
            reminderMinutesBefore: normalizedMinutes
        )
    }

    public static let `default` = AppSettings(
        feedURLString: "https://app.raynet.cz/holly/feed/ical/b1e5bdfaa49a",
        hourlySummaryEnabled: true,
        eventRemindersEnabled: true,
        reminderMinutesBefore: [5, 1]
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
