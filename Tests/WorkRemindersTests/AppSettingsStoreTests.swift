import Foundation
import Testing
@testable import WorkRemindersCore

@Test
func savesAndLoadsAppSettings() throws {
    let suiteName = "WorkRemindersTests.\(UUID().uuidString)"
    let userDefaults = UserDefaults(suiteName: suiteName)!
    defer { userDefaults.removePersistentDomain(forName: suiteName) }

    let store = AppSettingsStore(userDefaults: userDefaults)
    let settings = AppSettings(
        feedURLString: "https://example.com/test.ics",
        hourlySummaryEnabled: false,
        eventRemindersEnabled: true,
        reminderMinutesBefore: [30, 10, 1],
        eventStartedReminderEnabled: true,
        quietHoursEnabled: true,
        quietHoursStartMinutes: 22 * 60,
        quietHoursEndMinutes: 7 * 60,
        workdaysOnly: true,
        launchAtLogin: true
    )

    try store.save(settings)

    #expect(try store.load() == settings.normalized())
}

@Test
func normalizesExtendedAppSettings() {
    let settings = AppSettings(
        feedURLString: "  https://example.com/test.ics  ",
        hourlySummaryEnabled: true,
        eventRemindersEnabled: true,
        reminderMinutesBefore: [10, 1, 10, -5],
        eventStartedReminderEnabled: true,
        quietHoursEnabled: true,
        quietHoursStartMinutes: -10,
        quietHoursEndMinutes: 24 * 60 + 5,
        workdaysOnly: true,
        launchAtLogin: false
    )

    #expect(settings.normalized() == AppSettings(
        feedURLString: "https://example.com/test.ics",
        hourlySummaryEnabled: true,
        eventRemindersEnabled: true,
        reminderMinutesBefore: [10, 1],
        eventStartedReminderEnabled: true,
        quietHoursEnabled: true,
        quietHoursStartMinutes: 0,
        quietHoursEndMinutes: 1_439,
        workdaysOnly: true,
        launchAtLogin: false
    ))
}

@Test
func defaultSettingsDoNotContainFeedURL() throws {
    let suiteName = "WorkRemindersTests.\(UUID().uuidString)"
    let userDefaults = UserDefaults(suiteName: suiteName)!
    defer { userDefaults.removePersistentDomain(forName: suiteName) }

    let store = AppSettingsStore(userDefaults: userDefaults)

    #expect(try store.load().feedURLString.isEmpty)
}
