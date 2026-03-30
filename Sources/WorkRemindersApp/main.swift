import SwiftUI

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

final class AppDelegate: NSObject, NSApplicationDelegate {
    var onDidFinishLaunching: (() -> Void)?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        onDidFinishLaunching?()
    }
}
