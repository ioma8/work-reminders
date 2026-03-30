import SwiftUI
import UserNotifications

@main
struct WorkRemindersAppMain: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var controller: AppController

    init() {
        let controller = AppController()
        _controller = StateObject(wrappedValue: controller)
        appDelegate.onDidFinishLaunching = { controller.start() }
    }

    var body: some Scene {
        MenuBarExtra("Work Reminders", systemImage: "calendar") {
            MenuBarView(controller: controller)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    var onDidFinishLaunching: (() -> Void)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        UNUserNotificationCenter.current().delegate = self
        onDidFinishLaunching?()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
