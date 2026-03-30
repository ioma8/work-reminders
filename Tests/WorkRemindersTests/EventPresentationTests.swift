import Foundation
import Testing
@testable import WorkRemindersCore

@Test
func marksTodayEventsUsingCalendarDay() {
    let calendar = Calendar(identifier: .gregorian)
    let now = date(year: 2026, month: 3, day: 30, hour: 8, minute: 0)
    let todayEvent = Event(id: "today", title: "Today", startDate: date(year: 2026, month: 3, day: 30, hour: 10, minute: 0), endDate: date(year: 2026, month: 3, day: 30, hour: 11, minute: 0))
    let tomorrowEvent = Event(id: "tomorrow", title: "Tomorrow", startDate: date(year: 2026, month: 3, day: 31, hour: 10, minute: 0), endDate: date(year: 2026, month: 3, day: 31, hour: 11, minute: 0))

    #expect(EventPresentation.isToday(todayEvent, now: now, calendar: calendar))
    #expect(!EventPresentation.isToday(tomorrowEvent, now: now, calendar: calendar))
}

@Test
func listHeightGrowsWithItemCountButCapsAtHalfScreen() {
    #expect(EventPresentation.listHeight(for: 2, rowHeight: 72, maxScreenHeight: 1000) == 144)
    #expect(EventPresentation.listHeight(for: 20, rowHeight: 72, maxScreenHeight: 1000) == 500)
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
