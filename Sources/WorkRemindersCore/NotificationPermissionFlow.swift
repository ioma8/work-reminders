public enum NotificationPermissionState {
    case notDetermined
    case denied
    case authorized
}

public struct NotificationPermissionDecision: Equatable {
    public let notificationsEnabled: Bool
    public let shouldRequestAuthorization: Bool
    public let shouldOpenSettings: Bool
    public let guidanceText: String?

    public init(
        notificationsEnabled: Bool,
        shouldRequestAuthorization: Bool,
        shouldOpenSettings: Bool,
        guidanceText: String?
    ) {
        self.notificationsEnabled = notificationsEnabled
        self.shouldRequestAuthorization = shouldRequestAuthorization
        self.shouldOpenSettings = shouldOpenSettings
        self.guidanceText = guidanceText
    }
}

public enum NotificationPermissionFlow {
    public static func decision(for state: NotificationPermissionState) -> NotificationPermissionDecision {
        switch state {
        case .authorized:
            return NotificationPermissionDecision(
                notificationsEnabled: true,
                shouldRequestAuthorization: false,
                shouldOpenSettings: false,
                guidanceText: nil
            )
        case .notDetermined:
            return NotificationPermissionDecision(
                notificationsEnabled: false,
                shouldRequestAuthorization: true,
                shouldOpenSettings: false,
                guidanceText: nil
            )
        case .denied:
            return NotificationPermissionDecision(
                notificationsEnabled: false,
                shouldRequestAuthorization: false,
                shouldOpenSettings: true,
                guidanceText: "Notifications are off. Open System Settings > Notifications, select WorkReminders, and enable Allow Notifications."
            )
        }
    }
}
