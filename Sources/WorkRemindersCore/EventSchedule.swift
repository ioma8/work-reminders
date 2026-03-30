import Foundation

public enum EventSchedule {
    public static func upcomingEventsThisWeek(from events: [Event], now: Date, calendar: Calendar) -> [Event] {
        events
            .filter { $0.endDate > now && calendar.isDate($0.startDate, equalTo: now, toGranularity: .weekOfYear) }
            .sorted {
                if $0.startDate == $1.startDate {
                    return $0.endDate < $1.endDate
                }
                return $0.startDate < $1.startDate
            }
    }

    public static func reminderDates(for event: Event, now: Date) -> [Date] {
        reminderDates(for: event, now: now, minutesBefore: [5, 1])
    }

    public static func reminderDates(for event: Event, now: Date, minutesBefore: [Int]) -> [Date] {
        reminderEntries(for: event, now: now, minutesBefore: minutesBefore).map(\.fireDate)
    }

    public static func reminderEntries(for event: Event, now: Date, minutesBefore: [Int]) -> [ReminderEntry] {
        minutesBefore
            .compactMap { minutes -> ReminderEntry? in
                guard let fireDate = Calendar(identifier: .gregorian).date(byAdding: .minute, value: minutes * -1, to: event.startDate) else {
                    return nil
                }

                let timeInterval = fireDate.timeIntervalSince(now)
                guard timeInterval >= 1 else {
                    return nil
                }

                return ReminderEntry(
                    fireDate: fireDate,
                    minutesBefore: minutes,
                    timeIntervalSinceNow: timeInterval
                )
            }
            .sorted { $0.fireDate < $1.fireDate }
    }

    public static func eventNotifications(for events: [Event], settings: AppSettings, now: Date, calendar: Calendar) -> [EventNotification] {
        events
            .flatMap { event -> [EventNotification] in
                guard !event.isAllDay else { return [] }

                var notifications: [EventNotification] = []

                if settings.eventRemindersEnabled {
                    notifications += reminderEntries(for: event, now: now, minutesBefore: settings.reminderMinutesBefore)
                        .map {
                            EventNotification(
                                identifier: "\(event.id).pre-\($0.minutesBefore)",
                                fireDate: $0.fireDate,
                                kind: .preEvent(minutesBefore: $0.minutesBefore),
                                event: event
                            )
                        }
                }

                if settings.eventStartedReminderEnabled, event.startDate > now {
                    notifications.append(
                        EventNotification(
                            identifier: "\(event.id).start",
                            fireDate: event.startDate,
                            kind: .eventStarted,
                            event: event
                        )
                    )
                }

                return notifications.filter { shouldDeliverNotification(at: $0.fireDate, settings: settings, calendar: calendar) }
            }
            .sorted { $0.fireDate < $1.fireDate }
    }

    public static func shouldDeliverNotification(at fireDate: Date, settings: AppSettings, calendar: Calendar) -> Bool {
        if settings.workdaysOnly {
            let weekday = calendar.component(.weekday, from: fireDate)
            guard (2 ... 6).contains(weekday) else {
                return false
            }
        }

        guard settings.quietHoursEnabled else {
            return true
        }

        let minutes = calendar.component(.hour, from: fireDate) * 60 + calendar.component(.minute, from: fireDate)
        if settings.quietHoursStartMinutes == settings.quietHoursEndMinutes {
            return false
        }

        if settings.quietHoursStartMinutes < settings.quietHoursEndMinutes {
            return !(minutes >= settings.quietHoursStartMinutes && minutes < settings.quietHoursEndMinutes)
        }

        return !(minutes >= settings.quietHoursStartMinutes || minutes < settings.quietHoursEndMinutes)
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

public struct EventNotification: Equatable, Sendable {
    public let identifier: String
    public let fireDate: Date
    public let kind: EventNotificationKind
    public let event: Event

    public init(identifier: String, fireDate: Date, kind: EventNotificationKind, event: Event) {
        self.identifier = identifier
        self.fireDate = fireDate
        self.kind = kind
        self.event = event
    }
}

public enum EventNotificationKind: Equatable, Sendable {
    case preEvent(minutesBefore: Int)
    case eventStarted
}

public struct ReminderEntry: Equatable, Sendable {
    public let fireDate: Date
    public let minutesBefore: Int
    public let timeIntervalSinceNow: TimeInterval

    public init(fireDate: Date, minutesBefore: Int, timeIntervalSinceNow: TimeInterval) {
        self.fireDate = fireDate
        self.minutesBefore = minutesBefore
        self.timeIntervalSinceNow = timeIntervalSinceNow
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
