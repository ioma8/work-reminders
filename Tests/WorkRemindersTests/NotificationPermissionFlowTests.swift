import Testing
@testable import WorkRemindersCore

@Test
func deniedStatusRequiresOpeningSettings() {
    let flow = NotificationPermissionFlow.decision(for: .denied)

    #expect(flow.notificationsEnabled == false)
    #expect(flow.shouldRequestAuthorization == false)
    #expect(flow.shouldOpenSettings == true)
    #expect(flow.guidanceText == "Notifications are off. Open System Settings > Notifications, select WorkReminders, and enable Allow Notifications.")
}

@Test
func notDeterminedStatusRequestsAuthorization() {
    let flow = NotificationPermissionFlow.decision(for: .notDetermined)

    #expect(flow.notificationsEnabled == false)
    #expect(flow.shouldRequestAuthorization == true)
    #expect(flow.shouldOpenSettings == false)
}

@Test
func authorizedStatusNeedsNoExtraAction() {
    let flow = NotificationPermissionFlow.decision(for: .authorized)

    #expect(flow.notificationsEnabled == true)
    #expect(flow.shouldRequestAuthorization == false)
    #expect(flow.shouldOpenSettings == false)
    #expect(flow.guidanceText == nil)
}
