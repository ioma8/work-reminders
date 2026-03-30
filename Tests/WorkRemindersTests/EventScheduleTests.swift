import Foundation
import Testing
@testable import WorkRemindersCore

@Test
func filtersUpcomingEventsInCurrentWeek() {
    let calendar = Calendar(identifier: .gregorian)
    let now = date(year: 2026, month: 3, day: 30, hour: 10, minute: 0)
    let events = [
        Event(id: "current", title: "Current", startDate: date(year: 2026, month: 3, day: 30, hour: 9, minute: 45), endDate: date(year: 2026, month: 3, day: 30, hour: 10, minute: 15)),
        Event(id: "past", title: "Past", startDate: date(year: 2026, month: 3, day: 30, hour: 9, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 9, minute: 30)),
        Event(id: "soon", title: "Soon", startDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 30)),
        Event(id: "later", title: "Later", startDate: date(year: 2026, month: 4, day: 2, hour: 14, minute: 0), endDate: date(year: 2026, month: 4, day: 2, hour: 14, minute: 30)),
        Event(id: "next-week", title: "Next Week", startDate: date(year: 2026, month: 4, day: 6, hour: 10, minute: 0), endDate: date(year: 2026, month: 4, day: 6, hour: 10, minute: 30))
    ]

    let filtered = EventSchedule.upcomingEventsThisWeek(from: events, now: now, calendar: calendar)

    #expect(filtered.map(\.id) == ["current", "soon", "later"])
}

@Test
func buildsReminderOffsetsForFutureEvent() {
    let event = Event(id: "soon", title: "Soon", startDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 30))
    let now = date(year: 2026, month: 3, day: 30, hour: 10, minute: 50)

    let reminders = EventSchedule.reminderDates(for: event, now: now)

    #expect(reminders == [
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 55),
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 59)
    ])
}

@Test
func buildsConfiguredReminderOffsetsForFutureEvent() {
    let event = Event(id: "soon", title: "Soon", startDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 30))
    let now = date(year: 2026, month: 3, day: 30, hour: 10, minute: 20)

    let reminders = EventSchedule.reminderDates(for: event, now: now, minutesBefore: [1, 15, 30])

    #expect(reminders == [
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 30),
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 45),
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 59)
    ])
}

@Test
func buildsReminderEntriesWithStableIntervals() {
    let event = Event(id: "soon", title: "Soon", startDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 30))
    let now = date(year: 2026, month: 3, day: 30, hour: 10, minute: 20)

    let reminders = EventSchedule.reminderEntries(for: event, now: now, minutesBefore: [1, 15, 30])

    #expect(reminders.map(\.minutesBefore) == [30, 15, 1])
    #expect(reminders.map(\.fireDate) == [
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 30),
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 45),
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 59)
    ])
    #expect(reminders.map { Int($0.timeIntervalSinceNow) } == [600, 1500, 2340])
}

@Test
func skipsReminderEntriesAtOrAfterStartWindowHasPassed() {
    let event = Event(id: "soon", title: "Soon", startDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 30))
    let now = date(year: 2026, month: 3, day: 30, hour: 10, minute: 56)

    let reminders = EventSchedule.reminderEntries(for: event, now: now, minutesBefore: [5, 1])

    #expect(reminders.map(\.minutesBefore) == [1])
    #expect(reminders.map(\.fireDate) == [
        date(year: 2026, month: 3, day: 30, hour: 10, minute: 59)
    ])
}

@Test
func createsHourlySummaryBucketsForUpcomingWeek() {
    let calendar = Calendar(identifier: .gregorian)
    let now = date(year: 2026, month: 3, day: 30, hour: 10, minute: 15)
    let events = [
        Event(id: "first", title: "Design Review", startDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 30)),
        Event(id: "second", title: "Call", startDate: date(year: 2026, month: 3, day: 30, hour: 14, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 14, minute: 30))
    ]

    let summaries = EventSchedule.hourlySummaries(from: events, now: now, calendar: calendar)

    #expect(summaries.count == 4)
    #expect(summaries[0].fireDate == date(year: 2026, month: 3, day: 30, hour: 11, minute: 0))
    #expect(summaries[0].events.map(\.id) == ["first", "second"])
    #expect(summaries[1].fireDate == date(year: 2026, month: 3, day: 30, hour: 12, minute: 0))
    #expect(summaries[1].events.map(\.id) == ["second"])
    #expect(summaries[2].fireDate == date(year: 2026, month: 3, day: 30, hour: 13, minute: 0))
    #expect(summaries[2].events.map(\.id) == ["second"])
    #expect(summaries[3].fireDate == date(year: 2026, month: 3, day: 30, hour: 14, minute: 0))
    #expect(summaries[3].events.map(\.id) == ["second"])
}

@Test
func buildsEventNotificationsRespectingQuietHoursAndWorkdays() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!

    let settings = AppSettings(
        feedURLString: "https://example.com/test.ics",
        hourlySummaryEnabled: true,
        eventRemindersEnabled: true,
        reminderMinutesBefore: [5, 1],
        eventStartedReminderEnabled: true,
        quietHoursEnabled: true,
        quietHoursStartMinutes: 18 * 60,
        quietHoursEndMinutes: 8 * 60,
        workdaysOnly: true,
        launchAtLogin: false
    )
    let now = date(year: 2026, month: 3, day: 30, hour: 9, minute: 0)
    let events = [
        Event(id: "work", title: "Work", startDate: date(year: 2026, month: 3, day: 30, hour: 10, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 0), location: "Room A"),
        Event(id: "quiet", title: "Quiet", startDate: date(year: 2026, month: 3, day: 30, hour: 7, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 8, minute: 0)),
        Event(id: "weekend", title: "Weekend", startDate: date(year: 2026, month: 4, day: 4, hour: 10, minute: 0), endDate: date(year: 2026, month: 4, day: 4, hour: 11, minute: 0)),
        Event(id: "all-day", title: "All day", startDate: date(year: 2026, month: 3, day: 31, hour: 0, minute: 0), endDate: date(year: 2026, month: 4, day: 1, hour: 0, minute: 0), isAllDay: true)
    ]

    let notifications = EventSchedule.eventNotifications(for: events, settings: settings, now: now, calendar: calendar)

    #expect(notifications.map(\.identifier) == [
        "work.pre-5",
        "work.pre-1",
        "work.start"
    ])
}

@Test
func quietHoursWorkAcrossMidnight() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let settings = AppSettings(
        feedURLString: "",
        hourlySummaryEnabled: true,
        eventRemindersEnabled: true,
        reminderMinutesBefore: [5],
        eventStartedReminderEnabled: true,
        quietHoursEnabled: true,
        quietHoursStartMinutes: 22 * 60,
        quietHoursEndMinutes: 7 * 60,
        workdaysOnly: false,
        launchAtLogin: false
    )

    #expect(EventSchedule.shouldDeliverNotification(at: date(year: 2026, month: 3, day: 30, hour: 21, minute: 59), settings: settings, calendar: calendar))
    #expect(!EventSchedule.shouldDeliverNotification(at: date(year: 2026, month: 3, day: 30, hour: 22, minute: 1), settings: settings, calendar: calendar))
    #expect(!EventSchedule.shouldDeliverNotification(at: date(year: 2026, month: 3, day: 31, hour: 6, minute: 59), settings: settings, calendar: calendar))
    #expect(EventSchedule.shouldDeliverNotification(at: date(year: 2026, month: 3, day: 31, hour: 7, minute: 1), settings: settings, calendar: calendar))
}

private func date(year: Int, month: Int, day: Int, hour: Int, minute: Int) -> Date {
    Calendar(identifier: .gregorian).date(
        from: DateComponents(
            timeZone: TimeZone(secondsFromGMT: 0),
            year: year,
            month: month,
            day: day,
            hour: hour,
            minute: minute
        )
    )!
}
