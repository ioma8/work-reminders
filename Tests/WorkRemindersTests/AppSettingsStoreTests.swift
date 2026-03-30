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
        reminderMinutesBefore: [30, 10, 1]
    )

    try store.save(settings)

    #expect(try store.load() == settings.normalized())
}

@Test
func defaultSettingsDoNotContainFeedURL() throws {
    let suiteName = "WorkRemindersTests.\(UUID().uuidString)"
    let userDefaults = UserDefaults(suiteName: suiteName)!
    defer { userDefaults.removePersistentDomain(forName: suiteName) }

    let store = AppSettingsStore(userDefaults: userDefaults)

    #expect(try store.load().feedURLString.isEmpty)
}
