import AppKit
import SwiftUI

@MainActor
struct HoverPopover<PopoverContent: View>: NSViewRepresentable {
    var isPresented: Bool
    let preferredEdge: NSRectEdge
    let content: PopoverContent

    init(
        isPresented: Bool,
        preferredEdge: NSRectEdge = .maxX,
        @ViewBuilder content: () -> PopoverContent
    ) {
        self.isPresented = isPresented
        self.preferredEdge = preferredEdge
        self.content = content()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.update(
            anchorView: nsView,
            isPresented: isPresented,
            preferredEdge: preferredEdge,
            content: AnyView(content)
        )
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.close()
    }

    @MainActor
    final class Coordinator: NSObject, NSPopoverDelegate {
        private let popover = NSPopover()
        private var hostingController: NSHostingController<AnyView>?

        override init() {
            super.init()
            popover.behavior = .transient
            popover.animates = true
            popover.delegate = self
        }

        func update(anchorView: NSView, isPresented: Bool, preferredEdge: NSRectEdge, content: AnyView) {
            if hostingController == nil {
                let controller = NSHostingController(rootView: content)
                controller.view.frame.size = controller.view.fittingSize
                hostingController = controller
                popover.contentViewController = controller
            } else {
                hostingController?.rootView = content
            }

            popover.contentSize = hostingController?.view.fittingSize ?? NSSize(width: 280, height: 80)

            if isPresented {
                guard anchorView.window != nil else { return }
                if popover.isShown {
                    popover.contentViewController = hostingController
                    return
                }

                popover.show(relativeTo: anchorView.bounds, of: anchorView, preferredEdge: preferredEdge)
            } else if popover.isShown {
                popover.performClose(nil)
            }
        }

        func close() {
            if popover.isShown {
                popover.performClose(nil)
            }
        }
    }
}
