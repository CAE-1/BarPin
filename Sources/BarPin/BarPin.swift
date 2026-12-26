import SwiftUI
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var item: NSStatusItem!
    private let popover = NSPopover()
    private lazy var model = Model()
    private var choosing = false
    private var pendingClose: UUID?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Only the explicit login item should start BarPin again after logout.
        NSApp.disableRelaunchOnLogin()
        if let url = Bundle.main.url(forResource: "BarPin", withExtension: "icns"),
           let icon = NSImage(contentsOf: url) {
            NSApp.applicationIconImage = icon
        }
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = BarPinMark.menuIcon()
            button.toolTip = "BarPin"
            button.target = self
            button.action = #selector(toggle)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        let controller = NSHostingController(rootView: MainView(
            model: model,
            choose: { [weak self] in self?.chooseApps() },
            dismiss: { [weak self] in self?.popover.performClose(nil) }
        ))
        controller.sizingOptions = [.preferredContentSize]
        popover.contentViewController = controller
        popover.behavior = .transient
        popover.delegate = self
        // Lay out the SwiftUI content once without presenting a login window.
        controller.view.setFrameSize(controller.view.fittingSize)
        controller.view.layoutSubtreeIfNeeded()

        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didLaunchApplicationNotification] {
            center.addObserver(self, selector: #selector(update), name: name, object: nil)
        }
        center.addObserver(self, selector: #selector(changedSpace),
                           name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
    }

    @objc private func update() {
        if popover.isShown && pendingClose == nil { model.refresh() }
    }

    @objc private func changedSpace() {
        if popover.isShown && !choosing { closeImmediately() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        let event = NSAppleEventManager.shared().currentAppleEvent
        if event?.paramDescriptor(forKeyword: AEKeyword(keyAELaunchedAsLogInItem)) != nil { return false }
        if item != nil && !choosing { show() }
        return true
    }

    @objc private func toggle() {
        guard !choosing else { return }
        if NSApp.currentEvent?.type == .rightMouseUp {
            closeImmediately()
            let menu = NSMenu()
            menu.addItem(withTitle: tr("打开 BarPin", "Open BarPin"), action: #selector(show), keyEquivalent: "").target = self
            menu.addItem(.separator())
            menu.addItem(withTitle: tr("退出 BarPin", "Quit BarPin"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            item.menu = menu
            item.button?.performClick(nil)
            item.menu = nil
        } else if popover.isShown && pendingClose == nil {
            popover.performClose(nil)
        } else {
            show()
        }
    }

    @objc private func show() {
        guard let button = item.button, let anchor = button.window,
              !anchor.frame.isEmpty, !button.visibleRect.isEmpty else { return }
        if !popover.isShown {
            model.refresh()
            let below: NSRectEdge = button.isFlipped ? .maxY : .minY
            popover.animates = false
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: below)
            // Keep native resizing when switching between the list and Settings.
            popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        } else if pendingClose != nil {
            reveal()
        }
        popover.contentViewController?.view.window?.makeKey()
    }

    private func chooseApps() {
        guard !choosing else { return }
        choosing = true
        NSApp.activate(ignoringOtherApps: true)
        model.choose()
        choosing = false
        if !popover.isShown { show() }
    }

    private func closeImmediately() {
        popover.animates = false
        popover.close()
    }

    func popoverShouldClose(_ popover: NSPopover) -> Bool {
        // A click on the anchor is handled once on mouse-up by toggle().
        if let event = NSApp.currentEvent, let button = item.button,
           event.window === button.window, event.type == .leftMouseDown || event.type == .rightMouseDown {
            return false
        }
        guard !choosing, pendingClose == nil else { return false }
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              let window = popover.contentViewController?.view.window else {
            popover.animates = false
            return true
        }

        // An interrupted fade must never close a newly reopened panel.
        let request = UUID()
        pendingClose = request
        window.ignoresMouseEvents = true
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.30
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            window.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            Task { @MainActor in
                guard let self, self.pendingClose == request else { return }
                self.closeImmediately()
            }
        }
        return false
    }

    func popoverWillShow(_ notification: Notification) {
        guard let window = popover.contentViewController?.view.window else { return }
        window.ignoresMouseEvents = false
        window.alphaValue = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 1 : 0
    }

    func popoverDidShow(_ notification: Notification) {
        item.button?.highlight(true)
        // Let AppKit finish attaching the glass views before starting the fade.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.popover.isShown, self.pendingClose == nil else { return }
            self.reveal()
        }
    }

    private func reveal() {
        pendingClose = nil
        guard let window = popover.contentViewController?.view.window else { return }
        window.ignoresMouseEvents = false
        if NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            window.alphaValue = 1
            return
        }
        window.displayIfNeeded()
        // Keep text and glass at their final size throughout the transition.
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.38
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.28, 0.46, 0.4, 1)
            window.animator().alphaValue = 1
        }
    }

    func popoverDidClose(_ notification: Notification) {
        pendingClose = nil
        item.button?.highlight(false)
        if model.showingSettings { model.showingSettings = false }
        if !model.search.isEmpty { model.search = "" }
        if model.targeted { model.targeted = false }
    }
}

@main
struct BarPin {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}
