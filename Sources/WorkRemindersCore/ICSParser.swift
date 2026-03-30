import Foundation

public struct ICSParser: Sendable {
    private let now: Date
    private let calendar: Calendar
    private let expansionWindow: DateInterval

    public init(now: Date = Date(), calendar: Calendar = .current, expansionWindow: DateInterval? = nil) {
        self.now = now
        self.calendar = calendar

        if let expansionWindow {
            self.expansionWindow = expansionWindow
        } else {
            let start = calendar.date(byAdding: .day, value: -1, to: now) ?? now
            let end = calendar.date(byAdding: .day, value: 35, to: now) ?? now.addingTimeInterval(35 * 86_400)
            self.expansionWindow = DateInterval(start: start, end: end)
        }
    }

    public func parse(data: Data) throws -> [Event] {
        let raw = String(decoding: data, as: UTF8.self)
        let lines = unfoldedLines(from: raw)
        let properties = parseProperties(from: lines)

        var events: [Event] = []
        var currentProperties: [Property] = []
        var insideEvent = false

        for property in properties {
            switch property.name {
            case "BEGIN" where property.value == "VEVENT":
                insideEvent = true
                currentProperties = []
            case "END" where property.value == "VEVENT":
                if insideEvent {
                    events.append(contentsOf: try makeEvents(from: currentProperties))
                }
                insideEvent = false
            default:
                guard insideEvent else { continue }
                currentProperties.append(property)
            }
        }

        return events.sorted {
            if $0.startDate == $1.startDate {
                return $0.endDate < $1.endDate
            }
            return $0.startDate < $1.startDate
        }
    }

    private func makeEvents(from properties: [Property]) throws -> [Event] {
        let grouped = Dictionary(grouping: properties, by: \.name)
        guard
            let id = grouped["UID"]?.last?.value,
            let title = grouped["SUMMARY"]?.last?.value,
            let startProperty = grouped["DTSTART"]?.last
        else {
            return []
        }

        let startValue = try parseDateValue(startProperty)
        let endValue = try parseEndDateValue(grouped["DTEND"]?.last, start: startValue)
        let descriptionParts = grouped["DESCRIPTION"]?.last.map { Self.extractTrailingURL(from: $0.value) }
        let location = grouped["LOCATION"]?.last?.value

        let baseEvent = Event(
            id: id,
            title: title,
            startDate: startValue.date,
            endDate: endValue.date,
            location: location,
            isAllDay: startValue.isAllDay,
            descriptionText: descriptionParts?.text,
            linkURL: descriptionParts?.linkURL
        )

        let exdates = try parseExdates(grouped["EXDATE"] ?? [])
        guard let ruleProperty = grouped["RRULE"]?.last else {
            return eventOverlapsWindow(baseEvent) ? [baseEvent] : []
        }

        let rule = try parseRule(ruleProperty.value, start: startValue.date, isAllDay: startValue.isAllDay)
        return expandRecurringEvent(baseEvent, rule: rule, exdates: exdates)
    }

    private func expandRecurringEvent(_ event: Event, rule: RecurrenceRule, exdates: Set<Date>) -> [Event] {
        let candidates = recurrenceCandidates(for: event, rule: rule)
        let stampFormatter = Self.utcDateTimeFormatter

        return candidates.compactMap { occurrenceStart in
            guard !exdates.contains(occurrenceStart) else { return nil }
            let occurrenceEnd = occurrenceStart.addingTimeInterval(event.endDate.timeIntervalSince(event.startDate))
            let occurrence = Event(
                id: "\(event.id)#\(stampFormatter.string(from: occurrenceStart))",
                title: event.title,
                startDate: occurrenceStart,
                endDate: occurrenceEnd,
                location: event.location,
                isAllDay: event.isAllDay,
                descriptionText: event.descriptionText,
                linkURL: event.linkURL
            )

            return eventOverlapsWindow(occurrence) ? occurrence : nil
        }
    }

    private func recurrenceCandidates(for event: Event, rule: RecurrenceRule) -> [Date] {
        switch rule.frequency {
        case .daily:
            return dailyCandidates(for: event.startDate, rule: rule)
        case .weekly:
            return weeklyCandidates(for: event.startDate, rule: rule)
        case .monthly:
            return monthlyCandidates(for: event.startDate, rule: rule)
        case .yearly:
            return yearlyCandidates(for: event.startDate, rule: rule)
        }
    }

    private func dailyCandidates(for startDate: Date, rule: RecurrenceRule) -> [Date] {
        var results: [Date] = []
        var candidate = startDate
        var emitted = 0
        var iterations = 0

        while shouldContinue(candidate: candidate, emitted: emitted, rule: rule, iterations: iterations) {
            defer {
                candidate = calendar.date(byAdding: .day, value: rule.interval, to: candidate) ?? candidate
                iterations += 1
            }

            guard matchesByRules(candidate, rule: rule, frequency: .daily) else { continue }
            emitted += 1
            results.append(candidate)
        }

        return results
    }

    private func weeklyCandidates(for startDate: Date, rule: RecurrenceRule) -> [Date] {
        let weekdays = rule.byWeekdays.isEmpty ? [weekdayComponent(for: startDate)] : rule.byWeekdays.map(\.weekday)
        var results: [Date] = []
        var emitted = 0
        var day = min(expansionWindow.start, startDate)
        day = calendar.startOfDay(for: day)
        var iterations = 0

        while shouldContinue(candidate: day, emitted: emitted, rule: rule, iterations: iterations) {
            defer {
                day = calendar.date(byAdding: .day, value: 1, to: day) ?? day
                iterations += 1
            }

            let weeksFromStart = calendar.dateComponents([.weekOfYear], from: calendar.startOfDay(for: startDate), to: day).weekOfYear ?? 0
            guard weeksFromStart >= 0, weeksFromStart % rule.interval == 0 else { continue }
            guard weekdays.contains(weekdayComponent(for: day)) else { continue }

            let occurrence = mergeTime(from: startDate, intoDayContaining: day)
            guard matchesByRules(occurrence, rule: rule, frequency: .weekly) else { continue }
            emitted += 1
            results.append(occurrence)
        }

        return results
    }

    private func monthlyCandidates(for startDate: Date, rule: RecurrenceRule) -> [Date] {
        var results: [Date] = []
        var emitted = 0
        var monthCursor = monthAnchor(for: startDate)
        var iterations = 0

        while shouldContinue(candidate: monthCursor, emitted: emitted, rule: rule, iterations: iterations) {
            defer {
                monthCursor = calendar.date(byAdding: .month, value: rule.interval, to: monthCursor) ?? monthCursor
                iterations += 1
            }

            for occurrence in monthlyOccurrences(inMonthOf: monthCursor, startDate: startDate, rule: rule) {
                guard shouldIncludeOccurrence(occurrence, rule: rule, emitted: emitted) else { continue }
                emitted += 1
                results.append(occurrence)
            }
        }

        return results
    }

    private func yearlyCandidates(for startDate: Date, rule: RecurrenceRule) -> [Date] {
        var results: [Date] = []
        var emitted = 0
        var yearCursor = yearAnchor(for: startDate)
        var iterations = 0

        while shouldContinue(candidate: yearCursor, emitted: emitted, rule: rule, iterations: iterations) {
            defer {
                yearCursor = calendar.date(byAdding: .year, value: rule.interval, to: yearCursor) ?? yearCursor
                iterations += 1
            }

            for occurrence in yearlyOccurrences(inYearOf: yearCursor, startDate: startDate, rule: rule) {
                guard shouldIncludeOccurrence(occurrence, rule: rule, emitted: emitted) else { continue }
                emitted += 1
                results.append(occurrence)
            }
        }

        return results
    }

    private func monthlyOccurrences(inMonthOf month: Date, startDate: Date, rule: RecurrenceRule) -> [Date] {
        let dayValues = rule.byMonthDays.isEmpty ? [dayComponent(for: startDate)] : rule.byMonthDays
        let weekdays = rule.byWeekdays
        let startComponents = calendar.dateComponents([.hour, .minute, .second], from: startDate)

        if !weekdays.isEmpty {
            return weekdays.compactMap { descriptor in
                guard let day = nthWeekdayDate(inMonthOf: month, descriptor: descriptor) else { return nil }
                return calendar.date(bySettingHour: startComponents.hour ?? 0, minute: startComponents.minute ?? 0, second: startComponents.second ?? 0, of: day)
            }
        }

        return dayValues.compactMap { dayValue in
            var components = calendar.dateComponents([.year, .month], from: month)
            components.day = dayValue
            components.hour = startComponents.hour
            components.minute = startComponents.minute
            components.second = startComponents.second
            return calendar.date(from: components)
        }
    }

    private func yearlyOccurrences(inYearOf year: Date, startDate: Date, rule: RecurrenceRule) -> [Date] {
        let months = rule.byMonths.isEmpty ? [monthComponent(for: startDate)] : rule.byMonths
        let dayValues = rule.byMonthDays.isEmpty ? [dayComponent(for: startDate)] : rule.byMonthDays
        let weekdays = rule.byWeekdays
        let startComponents = calendar.dateComponents([.year], from: year)
        let timeComponents = calendar.dateComponents([.hour, .minute, .second], from: startDate)
        var occurrences: [Date] = []

        for monthValue in months {
            if !weekdays.isEmpty {
                for descriptor in weekdays {
                    var monthComponents = DateComponents()
                    monthComponents.year = startComponents.year
                    monthComponents.month = monthValue
                    monthComponents.day = 1
                    guard let monthDate = calendar.date(from: monthComponents),
                          let day = nthWeekdayDate(inMonthOf: monthDate, descriptor: descriptor),
                          let occurrence = calendar.date(bySettingHour: timeComponents.hour ?? 0, minute: timeComponents.minute ?? 0, second: timeComponents.second ?? 0, of: day) else {
                        continue
                    }
                    occurrences.append(occurrence)
                }
            } else {
                for dayValue in dayValues {
                    var components = DateComponents()
                    components.year = startComponents.year
                    components.month = monthValue
                    components.day = dayValue
                    components.hour = timeComponents.hour
                    components.minute = timeComponents.minute
                    components.second = timeComponents.second
                    if let occurrence = calendar.date(from: components) {
                        occurrences.append(occurrence)
                    }
                }
            }
        }

        return occurrences
    }

    private func shouldContinue(candidate: Date, emitted: Int, rule: RecurrenceRule, iterations: Int) -> Bool {
        if let count = rule.count, emitted >= count { return false }
        if let until = rule.until, candidate > until { return false }
        if candidate > expansionWindow.end { return false }
        return iterations < 2_000
    }

    private func shouldIncludeOccurrence(_ occurrence: Date, rule: RecurrenceRule, emitted: Int) -> Bool {
        if let until = rule.until, occurrence > until { return false }
        if let count = rule.count, emitted >= count { return false }
        if occurrence > expansionWindow.end { return false }
        return matchesByRules(occurrence, rule: rule, frequency: rule.frequency)
    }

    private func matchesByRules(_ date: Date, rule: RecurrenceRule, frequency: Frequency) -> Bool {
        if let until = rule.until, date > until { return false }
        if !rule.byMonths.isEmpty && !rule.byMonths.contains(monthComponent(for: date)) { return false }
        if !rule.byMonthDays.isEmpty && !rule.byMonthDays.contains(dayComponent(for: date)) { return false }

        if !rule.byWeekdays.isEmpty, frequency == .daily || frequency == .yearly {
            let weekday = weekdayComponent(for: date)
            guard rule.byWeekdays.contains(where: { $0.weekday == weekday && ($0.ordinal == nil || ordinalMatches(date: date, descriptor: $0)) }) else {
                return false
            }
        }

        return true
    }

    private func ordinalMatches(date: Date, descriptor: ByWeekday) -> Bool {
        guard let ordinal = descriptor.ordinal else { return true }
        let monthStart = monthAnchor(for: date)
        let matchingDays = daysMatchingWeekday(inMonthOf: monthStart, weekday: descriptor.weekday)
        guard let index = matchingDays.firstIndex(where: { calendar.isDate($0, inSameDayAs: date) }) else {
            return false
        }

        if ordinal > 0 {
            return index == ordinal - 1
        }

        return matchingDays.count + ordinal == index
    }

    private func nthWeekdayDate(inMonthOf month: Date, descriptor: ByWeekday) -> Date? {
        let matchingDays = daysMatchingWeekday(inMonthOf: month, weekday: descriptor.weekday)
        guard !matchingDays.isEmpty else { return nil }

        if let ordinal = descriptor.ordinal {
            if ordinal > 0 {
                let index = ordinal - 1
                return matchingDays.indices.contains(index) ? matchingDays[index] : nil
            }

            let index = matchingDays.count + ordinal
            return matchingDays.indices.contains(index) ? matchingDays[index] : nil
        }

        return matchingDays.first
    }

    private func daysMatchingWeekday(inMonthOf month: Date, weekday: Int) -> [Date] {
        guard
            let monthRange = calendar.range(of: .day, in: .month, for: month),
            let year = calendar.dateComponents([.year], from: month).year,
            let monthValue = calendar.dateComponents([.month], from: month).month
        else {
            return []
        }

        return monthRange.compactMap { day in
            let date = calendar.date(from: DateComponents(year: year, month: monthValue, day: day))
            guard let date, weekdayComponent(for: date) == weekday else { return nil }
            return date
        }
    }

    private func parseExdates(_ properties: [Property]) throws -> Set<Date> {
        var dates = Set<Date>()

        for property in properties {
            for rawValue in property.value.split(separator: ",").map(String.init) {
                var cloned = property
                cloned.value = rawValue
                dates.insert(try parseDateValue(cloned).date)
            }
        }

        return dates
    }

    private func parseEndDateValue(_ property: Property?, start: ParsedDateValue) throws -> ParsedDateValue {
        if let property {
            return try parseDateValue(property)
        }

        let fallbackEnd = start.isAllDay
            ? calendar.date(byAdding: .day, value: 1, to: start.date)
            : calendar.date(byAdding: .hour, value: 1, to: start.date)
        return ParsedDateValue(date: fallbackEnd ?? start.date, isAllDay: start.isAllDay)
    }

    private func parseDateValue(_ property: Property) throws -> ParsedDateValue {
        let valueType = property.parameters["VALUE"]?.first?.uppercased()
        let timeZoneIdentifier = property.parameters["TZID"]?.first

        if valueType == "DATE" {
            guard let date = Self.dateOnlyFormatter.date(from: property.value) else {
                throw ICSParserError.invalidDate(property.value)
            }
            return ParsedDateValue(date: date, isAllDay: true)
        }

        if property.value.hasSuffix("Z") {
            guard let date = Self.utcDateTimeFormatter.date(from: property.value) else {
                throw ICSParserError.invalidDate(property.value)
            }
            return ParsedDateValue(date: date, isAllDay: false)
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd'T'HHmmss"

        if let timeZoneIdentifier, let timeZone = TimeZone(identifier: timeZoneIdentifier) {
            formatter.timeZone = timeZone
        } else {
            formatter.timeZone = calendar.timeZone
        }

        guard let date = formatter.date(from: property.value) else {
            throw ICSParserError.invalidDate(property.value)
        }

        return ParsedDateValue(date: date, isAllDay: false)
    }

    private func parseRule(_ value: String, start: Date, isAllDay: Bool) throws -> RecurrenceRule {
        var frequency: Frequency?
        var interval = 1
        var count: Int?
        var until: Date?
        var byMonths: [Int] = []
        var byMonthDays: [Int] = []
        var byWeekdays: [ByWeekday] = []

        for part in value.split(separator: ";") {
            let pair = part.split(separator: "=", maxSplits: 1).map(String.init)
            guard pair.count == 2 else { continue }

            switch pair[0].uppercased() {
            case "FREQ":
                frequency = Frequency(rawValue: pair[1].uppercased())
            case "INTERVAL":
                interval = max(1, Int(pair[1]) ?? 1)
            case "COUNT":
                count = Int(pair[1])
            case "UNTIL":
                until = try parseRuleUntil(pair[1], isAllDay: isAllDay)
            case "BYMONTH":
                byMonths = pair[1].split(separator: ",").compactMap { Int($0) }
            case "BYMONTHDAY":
                byMonthDays = pair[1].split(separator: ",").compactMap { Int($0) }
            case "BYDAY":
                byWeekdays = pair[1].split(separator: ",").compactMap(ByWeekday.init)
            default:
                continue
            }
        }

        guard let frequency else {
            throw ICSParserError.invalidRule(value)
        }

        return RecurrenceRule(
            frequency: frequency,
            interval: interval,
            count: count,
            until: until,
            byMonths: byMonths,
            byMonthDays: byMonthDays,
            byWeekdays: byWeekdays
        )
    }

    private func parseRuleUntil(_ value: String, isAllDay: Bool) throws -> Date {
        if isAllDay, let date = Self.dateOnlyFormatter.date(from: value) {
            return date
        }

        if value.hasSuffix("Z"), let date = Self.utcDateTimeFormatter.date(from: value) {
            return date
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = "yyyyMMdd'T'HHmmss"

        if let date = formatter.date(from: value) {
            return date
        }

        throw ICSParserError.invalidRule(value)
    }

    private func eventOverlapsWindow(_ event: Event) -> Bool {
        event.endDate > expansionWindow.start && event.startDate < expansionWindow.end
    }

    private func parseProperties(from lines: [String]) -> [Property] {
        lines.compactMap { line in
            guard let separatorIndex = line.firstIndex(of: ":") else {
                return nil
            }

            let header = String(line[..<separatorIndex])
            let value = unescapeText(String(line[line.index(after: separatorIndex)...]))
            let headerParts = header.split(separator: ";").map(String.init)
            let name = headerParts.first?.uppercased() ?? ""
            let parameters = headerParts.dropFirst().reduce(into: [String: [String]]()) { partialResult, part in
                let pair = part.split(separator: "=", maxSplits: 1).map(String.init)
                guard pair.count == 2 else { return }
                partialResult[pair[0].uppercased()] = pair[1].split(separator: ",").map(String.init)
            }

            return Property(name: name, parameters: parameters, value: value)
        }
    }

    private func unfoldedLines(from raw: String) -> [String] {
        let normalized = raw.replacingOccurrences(of: "\r\n", with: "\n")
        var lines: [String] = []

        for line in normalized.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) {
            if let firstCharacter = line.first, (firstCharacter == " " || firstCharacter == "\t"), !lines.isEmpty {
                lines[lines.count - 1] += String(line.dropFirst())
            } else {
                lines.append(line)
            }
        }

        return lines
    }

    private func unescapeText(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\n", with: "\n")
            .replacingOccurrences(of: "\\,", with: ",")
            .replacingOccurrences(of: "\\;", with: ";")
            .replacingOccurrences(of: "\\\\", with: "\\")
    }

    private func mergeTime(from reference: Date, intoDayContaining day: Date) -> Date {
        let timeComponents = calendar.dateComponents([.hour, .minute, .second], from: reference)
        return calendar.date(
            bySettingHour: timeComponents.hour ?? 0,
            minute: timeComponents.minute ?? 0,
            second: timeComponents.second ?? 0,
            of: day
        ) ?? day
    }

    private func monthAnchor(for date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: date)) ?? date
    }

    private func yearAnchor(for date: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year], from: date)) ?? date
    }

    private func weekdayComponent(for date: Date) -> Int {
        calendar.component(.weekday, from: date)
    }

    private func dayComponent(for date: Date) -> Int {
        calendar.component(.day, from: date)
    }

    private func monthComponent(for date: Date) -> Int {
        calendar.component(.month, from: date)
    }

    private static let dateOnlyFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd"
        return formatter
    }()

    static let utcDateTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        return formatter
    }()

    private static func extractTrailingURL(from text: String) -> (text: String?, linkURL: URL?) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard
            let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue),
            let lastMatch = detector.matches(
                in: trimmed,
                options: [],
                range: NSRange(trimmed.startIndex..<trimmed.endIndex, in: trimmed)
            ).last,
            let url = lastMatch.url,
            let matchRange = Range(lastMatch.range, in: trimmed),
            matchRange.upperBound == trimmed.endIndex
        else {
            return (trimmed.isEmpty ? nil : trimmed, nil)
        }

        let remainingText = trimmed[..<matchRange.lowerBound].trimmingCharacters(in: .whitespacesAndNewlines)
        return (remainingText.isEmpty ? nil : String(remainingText), url)
    }
}

public enum ICSParserError: Error {
    case invalidDate(String)
    case invalidRule(String)
}

private struct Property {
    var name: String
    var parameters: [String: [String]]
    var value: String
}

private struct ParsedDateValue {
    let date: Date
    let isAllDay: Bool
}

private struct RecurrenceRule {
    let frequency: Frequency
    let interval: Int
    let count: Int?
    let until: Date?
    let byMonths: [Int]
    let byMonthDays: [Int]
    let byWeekdays: [ByWeekday]
}

private enum Frequency: String {
    case daily = "DAILY"
    case weekly = "WEEKLY"
    case monthly = "MONTHLY"
    case yearly = "YEARLY"
}

private struct ByWeekday {
    let ordinal: Int?
    let weekday: Int

    init?(_ rawValue: Substring) {
        self.init(String(rawValue))
    }

    init?(_ rawValue: String) {
        let uppercased = rawValue.uppercased()
        guard uppercased.count >= 2 else { return nil }
        let dayCode = String(uppercased.suffix(2))
        guard let weekday = Self.weekdayByCode[dayCode] else { return nil }
        let ordinalText = String(uppercased.dropLast(2))
        self.ordinal = ordinalText.isEmpty ? nil : Int(ordinalText)
        self.weekday = weekday
    }

    private static let weekdayByCode = [
        "SU": 1,
        "MO": 2,
        "TU": 3,
        "WE": 4,
        "TH": 5,
        "FR": 6,
        "SA": 7
    ]
}
