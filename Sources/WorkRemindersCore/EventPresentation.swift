import Foundation

public enum EventPresentation {
    public static func isCurrent(_ event: Event, now: Date) -> Bool {
        event.startDate <= now && event.endDate > now
    }

    public static func isToday(_ event: Event, now: Date, calendar: Calendar) -> Bool {
        calendar.isDate(event.startDate, inSameDayAs: now)
    }

    public static func compactDateLabel(for event: Event) -> String {
        compactDateFormatter.string(from: event.startDate)
    }

    public static func timeRangeLabel(for event: Event) -> String {
        if event.isAllDay {
            return "All day"
        }
        return "\(timeFormatter.string(from: event.startDate))-\(timeFormatter.string(from: event.endDate))"
    }

    public static func notificationTimeLabel(for date: Date, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.autoupdatingCurrent
        formatter.timeZone = calendar.timeZone
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }

    public static func listHeight(for itemCount: Int, rowHeight: Double, maxScreenHeight: Double) -> Double {
        let contentHeight = Double(max(0, itemCount)) * rowHeight
        let maxHeight = maxScreenHeight * 0.5
        return min(contentHeight, maxHeight)
    }

    private static let compactDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale.autoupdatingCurrent
        formatter.timeZone = .autoupdatingCurrent
        formatter.setLocalizedDateFormatFromTemplate("dM")
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = "H:mm"
        return formatter
    }()
}
