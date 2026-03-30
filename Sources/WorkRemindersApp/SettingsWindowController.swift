import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController {
    private weak var appController: AppController?
    private var window: NSWindow?

    init(appController: AppController) {
        self.appController = appController
    }

    func show() {
        guard let appController else { return }

        if window == nil {
            let hostingController = NSHostingController(
                rootView: SettingsView(
                    controller: appController,
                    initialSettings: appController.settings,
                    onClose: { [weak self] in self?.window?.close() }
                )
            )

            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 520, height: 420),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            window.title = "Settings"
            window.center()
            window.isReleasedWhenClosed = false
            window.contentViewController = hostingController
            self.window = window
        } else if let hostingController = window?.contentViewController as? NSHostingController<SettingsView> {
            hostingController.rootView = SettingsView(
                controller: appController,
                initialSettings: appController.settings,
                onClose: { [weak self] in self?.window?.close() }
            )
        }

        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }
}
