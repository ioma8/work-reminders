import Foundation

public struct ICSParser {
    public init() {}

    public func parse(data: Data) throws -> [Event] {
        let raw = String(decoding: data, as: UTF8.self)
        let lines = unfoldedLines(from: raw)

        var events: [Event] = []
        var current: [String: String] = [:]
        var insideEvent = false

        for line in lines {
            switch line {
            case "BEGIN:VEVENT":
                insideEvent = true
                current = [:]
            case "END:VEVENT":
                if let event = try makeEvent(from: current) {
                    events.append(event)
                }
                insideEvent = false
            default:
                guard insideEvent, let separatorIndex = line.firstIndex(of: ":") else {
                    continue
                }

                let key = String(line[..<separatorIndex]).split(separator: ";", maxSplits: 1).first.map(String.init) ?? ""
                let value = unescapeText(String(line[line.index(after: separatorIndex)...]))
                current[key] = value
            }
        }

        return events
    }

    private func makeEvent(from fields: [String: String]) throws -> Event? {
        guard
            let id = fields["UID"],
            let title = fields["SUMMARY"],
            let startValue = fields["DTSTART"],
            let endValue = fields["DTEND"],
            let startDate = Self.utcFormatter.date(from: startValue),
            let endDate = Self.utcFormatter.date(from: endValue)
        else {
            return nil
        }

        let descriptionParts = fields["DESCRIPTION"].map(Self.extractTrailingURL)
        return Event(
            id: id,
            title: title,
            startDate: startDate,
            endDate: endDate,
            descriptionText: descriptionParts?.text,
            linkURL: descriptionParts?.linkURL
        )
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

    private static let utcFormatter: DateFormatter = {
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
