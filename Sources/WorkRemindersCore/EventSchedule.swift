import Foundation

public enum EventSchedule {
    public static func upcomingEventsThisWeek(from events: [Event], now: Date, calendar: Calendar) -> [Event] {
        events
            .filter { $0.startDate > now && calendar.isDate($0.startDate, equalTo: now, toGranularity: .weekOfYear) }
            .sorted { $0.startDate < $1.startDate }
    }

    public static func reminderDates(for event: Event, now: Date) -> [Date] {
        reminderDates(for: event, now: now, minutesBefore: [5, 1])
    }

    public static func reminderDates(for event: Event, now: Date, minutesBefore: [Int]) -> [Date] {
        minutesBefore
            .map { $0 * -1 }
            .compactMap { Calendar(identifier: .gregorian).date(byAdding: .minute, value: $0, to: event.startDate) }
            .filter { $0 > now }
            .sorted()
    }

    public static func hourlySummaries(from events: [Event], now: Date, calendar: Calendar) -> [HourlySummary] {
        let weeklyEvents = upcomingEventsThisWeek(from: events, now: now, calendar: calendar)
        guard
            let firstFireDate = nextTopOfHour(after: now, calendar: calendar),
            let lastEvent = weeklyEvents.last
        else {
            return []
        }

        var summaries: [HourlySummary] = []
        var cursor = firstFireDate

        while cursor <= lastEvent.startDate {
            let visibleEvents = weeklyEvents.filter { $0.startDate >= cursor }
            if !visibleEvents.isEmpty {
                summaries.append(HourlySummary(fireDate: cursor, events: visibleEvents))
            }

            guard let nextCursor = calendar.date(byAdding: .hour, value: 1, to: cursor) else {
                break
            }
            cursor = nextCursor
        }

        return summaries
    }

    private static func nextTopOfHour(after date: Date, calendar: Calendar) -> Date? {
        let currentHour = calendar.dateInterval(of: .hour, for: date)?.start
        return currentHour.flatMap { calendar.date(byAdding: .hour, value: 1, to: $0) }
    }
}

public struct HourlySummary: Equatable, Sendable {
    public let fireDate: Date
    public let events: [Event]

    public init(fireDate: Date, events: [Event]) {
        self.fireDate = fireDate
        self.events = events
    }
}
