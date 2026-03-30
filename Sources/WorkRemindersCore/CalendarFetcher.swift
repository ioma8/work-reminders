import Foundation

public struct CalendarFetcher: Sendable {
    public init() {}

    public func fetchEvents(from url: URL, parser: ICSParser = ICSParser()) async throws -> [Event] {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let httpResponse = response as? HTTPURLResponse, (200 ..< 300).contains(httpResponse.statusCode) else {
            throw CalendarFetcherError.invalidResponse
        }

        return try parser.parse(data: data).sorted { $0.startDate < $1.startDate }
    }
}

public enum CalendarFetcherError: Error {
    case invalidResponse
}
