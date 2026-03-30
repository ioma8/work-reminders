import AppKit
import SwiftUI
import UserNotifications

@main
struct WorkRemindersAppMain: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var controller: AppController

    init() {
        let controller = AppController()
        _controller = StateObject(wrappedValue: controller)
        appDelegate.configure(controller: controller)
        appDelegate.onDidFinishLaunching = { controller.start() }
    }

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    var onDidFinishLaunching: (() -> Void)?

    private weak var controller: AppController?
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private lazy var statusMenu: NSMenu = {
        let menu = NSMenu()
        menu.addItem(
            withTitle: "Settings",
            action: #selector(openSettingsFromMenu),
            keyEquivalent: ","
        )
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        return menu
    }()

    func configure(controller: AppController) {
        self.controller = controller
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        UNUserNotificationCenter.current().delegate = self
        installStatusItem()
        onDidFinishLaunching?()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    @MainActor @objc
    private func handleStatusItemClick(_ sender: AnyObject?) {
        guard let event = NSApp.currentEvent else {
            togglePopover()
            return
        }

        switch event.type {
        case .rightMouseUp:
            showContextMenu()
        default:
            togglePopover()
        }
    }

    @MainActor @objc
    private func openSettingsFromMenu() {
        hidePopover()
        controller?.openSettingsWindow()
    }

    @MainActor @objc
    private func quitApp() {
        NSApplication.shared.terminate(nil)
    }

    @MainActor
    private func installStatusItem() {
        let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }

        button.image = NSImage(systemSymbolName: "calendar", accessibilityDescription: "Work Reminders")
        button.target = self
        button.action = #selector(handleStatusItemClick(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])

        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentSize = NSSize(width: 460, height: 620)
        popover.animates = true
        popover.contentViewController = hostingController()

        self.statusItem = statusItem
        self.popover = popover
    }

    @MainActor
    private func togglePopover() {
        guard let popover else { return }
        if popover.isShown {
            hidePopover()
        } else {
            showPopover()
        }
    }

    @MainActor
    private func showPopover() {
        guard let popover, let button = statusItem?.button else { return }
        popover.contentViewController = hostingController()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
    }

    @MainActor
    private func hidePopover() {
        popover?.performClose(nil)
    }

    @MainActor
    private func showContextMenu() {
        hidePopover()
        guard let statusItem else { return }
        statusItem.menu = statusMenu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @MainActor
    private func hostingController() -> NSHostingController<MenuBarView> {
        guard let controller else {
            fatalError("AppController must be configured before the status item is shown.")
        }

        return NSHostingController(rootView: MenuBarView(controller: controller))
    }
}
