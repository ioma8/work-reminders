import Foundation

public struct Event: Codable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let startDate: Date
    public let endDate: Date
    public let descriptionText: String?
    public let linkURL: URL?

    public init(
        id: String,
        title: String,
        startDate: Date,
        endDate: Date,
        descriptionText: String? = nil,
        linkURL: URL? = nil
    ) {
        self.id = id
        self.title = title
        self.startDate = startDate
        self.endDate = endDate
        self.descriptionText = descriptionText
        self.linkURL = linkURL
    }
}
