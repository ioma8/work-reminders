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
