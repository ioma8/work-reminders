import Foundation

public enum EventPresentation {
    public static func isToday(_ event: Event, now: Date, calendar: Calendar) -> Bool {
        calendar.isDate(event.startDate, inSameDayAs: now)
    }

    public static func listHeight(for itemCount: Int, rowHeight: Double, maxScreenHeight: Double) -> Double {
        let contentHeight = Double(max(0, itemCount)) * rowHeight
        let maxHeight = maxScreenHeight * 0.5
        return min(contentHeight, maxHeight)
    }
}
