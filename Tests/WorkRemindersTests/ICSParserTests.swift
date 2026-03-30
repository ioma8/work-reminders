import Foundation
import Testing
@testable import WorkRemindersCore

@Test
func parsesBasicVEVENTFields() throws {
    let ics = """
    BEGIN:VCALENDAR
    VERSION:2.0
    BEGIN:VEVENT
    UID:event-1@example.com
    SUMMARY:Weekly Sync
    DTSTART:20260330T090000Z
    DTEND:20260330T093000Z
    END:VEVENT
    END:VCALENDAR
    """

    let events = try ICSParser().parse(data: Data(ics.utf8))

    #expect(events.count == 1)
    #expect(events[0].id == "event-1@example.com")
    #expect(events[0].title == "Weekly Sync")
    let calendar = Calendar(identifier: .gregorian)
    let timeZone = TimeZone(secondsFromGMT: 0)
    let startDate = calendar.date(from: DateComponents(timeZone: timeZone, year: 2026, month: 3, day: 30, hour: 9, minute: 0, second: 0))
    let endDate = calendar.date(from: DateComponents(timeZone: timeZone, year: 2026, month: 3, day: 30, hour: 9, minute: 30, second: 0))

    #expect(events[0].startDate == startDate)
    #expect(events[0].endDate == endDate)
}

@Test
func parsesLinkFromDescription() throws {
    let ics = """
    BEGIN:VCALENDAR
    VERSION:2.0
    BEGIN:VEVENT
    UID:event-2@example.com
    SUMMARY:Follow up
    DTSTART:20260330T090000Z
    DTEND:20260330T093000Z
    DESCRIPTION:Join here https://example.com/meeting?id=42
    END:VEVENT
    END:VCALENDAR
    """

    let events = try ICSParser().parse(data: Data(ics.utf8))

    #expect(events.count == 1)
    #expect(events[0].linkURL?.absoluteString == "https://example.com/meeting?id=42")
    #expect(events[0].descriptionText == "Join here")
}

@Test
func onlyParsesTrailingLinkFromDescription() throws {
    let ics = """
    BEGIN:VCALENDAR
    VERSION:2.0
    BEGIN:VEVENT
    UID:event-3@example.com
    SUMMARY:Notes
    DTSTART:20260330T090000Z
    DTEND:20260330T093000Z
    DESCRIPTION:Reference https://example.com/inside but open this one https://example.com/final
    END:VEVENT
    END:VCALENDAR
    """

    let events = try ICSParser().parse(data: Data(ics.utf8))

    #expect(events.count == 1)
    #expect(events[0].linkURL?.absoluteString == "https://example.com/final")
    #expect(events[0].descriptionText == "Reference https://example.com/inside but open this one")
}

@Test
func parsesAllDayEventAndLocation() throws {
    let ics = """
    BEGIN:VCALENDAR
    VERSION:2.0
    BEGIN:VEVENT
    UID:event-4@example.com
    SUMMARY:Holiday
    DTSTART;VALUE=DATE:20260330
    DTEND;VALUE=DATE:20260331
    LOCATION:Prague
    END:VEVENT
    END:VCALENDAR
    """

    let parser = ICSParser(now: date(year: 2026, month: 3, day: 29, hour: 0, minute: 0))
    let events = try parser.parse(data: Data(ics.utf8))

    #expect(events.count == 1)
    #expect(events[0].isAllDay)
    #expect(events[0].location == "Prague")
    #expect(events[0].startDate == date(year: 2026, month: 3, day: 30, hour: 0, minute: 0))
    #expect(events[0].endDate == date(year: 2026, month: 3, day: 31, hour: 0, minute: 0))
}

@Test
func parsesTZIDAndFloatingDateTimes() throws {
    let ics = """
    BEGIN:VCALENDAR
    VERSION:2.0
    BEGIN:VEVENT
    UID:event-5@example.com
    SUMMARY:Prague Time
    DTSTART;TZID=Europe/Prague:20260330T100000
    DTEND;TZID=Europe/Prague:20260330T110000
    END:VEVENT
    BEGIN:VEVENT
    UID:event-6@example.com
    SUMMARY:Floating Time
    DTSTART:20260330T150000
    DTEND:20260330T153000
    END:VEVENT
    END:VCALENDAR
    """

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Prague")!
    let parser = ICSParser(now: calendar.date(from: DateComponents(year: 2026, month: 3, day: 29, hour: 0, minute: 0))!, calendar: calendar)
    let events = try parser.parse(data: Data(ics.utf8))

    #expect(events.count == 2)
    #expect(events[0].startDate == calendar.date(from: DateComponents(year: 2026, month: 3, day: 30, hour: 10, minute: 0)))
    #expect(events[1].startDate == calendar.date(from: DateComponents(year: 2026, month: 3, day: 30, hour: 15, minute: 0)))
}

@Test
func expandsRecurringEventsAndAppliesExdate() throws {
    let ics = """
    BEGIN:VCALENDAR
    VERSION:2.0
    BEGIN:VEVENT
    UID:event-7@example.com
    SUMMARY:Daily Standup
    DTSTART:20260330T090000Z
    DTEND:20260330T093000Z
    RRULE:FREQ=DAILY;COUNT=4
    EXDATE:20260401T090000Z
    END:VEVENT
    END:VCALENDAR
    """

    let parser = ICSParser(
        now: date(year: 2026, month: 3, day: 29, hour: 0, minute: 0),
        expansionWindow: DateInterval(
            start: date(year: 2026, month: 3, day: 29, hour: 0, minute: 0),
            end: date(year: 2026, month: 4, day: 5, hour: 0, minute: 0)
        )
    )
    let events = try parser.parse(data: Data(ics.utf8))

    #expect(events.map(\.id) == [
        "event-7@example.com#20260330T090000Z",
        "event-7@example.com#20260331T090000Z",
        "event-7@example.com#20260402T090000Z"
    ])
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
