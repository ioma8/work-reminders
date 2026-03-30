import Foundation
import Testing
@testable import WorkRemindersCore

@Test
func savesAndLoadsEventSnapshot() throws {
    let fileURL = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent(UUID().uuidString)
        .appendingPathExtension("json")
    let store = EventStore(fileURL: fileURL)
    let events = [
        Event(
            id: "event-1",
            title: "Weekly Sync",
            startDate: date(year: 2026, month: 3, day: 30, hour: 9, minute: 0),
            endDate: date(year: 2026, month: 3, day: 30, hour: 9, minute: 30),
            location: "Meeting room A",
            isAllDay: false
        ),
        Event(
            id: "event-2",
            title: "Holiday",
            startDate: date(year: 2026, month: 3, day: 31, hour: 0, minute: 0),
            endDate: date(year: 2026, month: 4, day: 1, hour: 0, minute: 0),
            isAllDay: true
        )
    ]

    try store.save(events)

    let loaded = try store.load()

    #expect(loaded == events)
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
