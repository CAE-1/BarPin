import SwiftUI
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    private var item: NSStatusItem!
    private let popover = NSPopover()
    private lazy var model = Model()
    private var choosing = false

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

        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didLaunchApplicationNotification] {
            center.addObserver(self, selector: #selector(update), name: name, object: nil)
        }
        center.addObserver(self, selector: #selector(changedSpace),
                           name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
    }

    @objc private func update() {
        if popover.isShown { model.refresh() }
    }

    @objc private func changedSpace() {
        if popover.isShown && !choosing { popover.performClose(nil) }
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
            popover.close()
            let menu = NSMenu()
            menu.addItem(withTitle: tr("打开 BarPin", "Open BarPin"), action: #selector(show), keyEquivalent: "").target = self
            menu.addItem(.separator())
            menu.addItem(withTitle: tr("退出 BarPin", "Quit BarPin"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
            item.menu = menu
            item.button?.performClick(nil)
            item.menu = nil
        } else if popover.isShown {
            popover.close()
        } else {
            show()
        }
    }

    @objc private func show() {
        guard let button = item.button, let anchor = button.window,
              !anchor.frame.isEmpty, !button.visibleRect.isEmpty else { return }
        model.refresh()
        if !popover.isShown {
            popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            let below: NSRectEdge = button.isFlipped ? .maxY : .minY
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: below)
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

    func popoverShouldClose(_ popover: NSPopover) -> Bool {
        // A click on the anchor is handled once on mouse-up by toggle().
        if let event = NSApp.currentEvent, let button = item.button,
           event.window === button.window, event.type == .leftMouseDown || event.type == .rightMouseDown {
            return false
        }
        return !choosing
    }

    func popoverDidShow(_ notification: Notification) {
        item.button?.highlight(true)
    }

    func popoverDidClose(_ notification: Notification) {
        item.button?.highlight(false)
        model.showingSettings = false
        model.search = ""
        model.targeted = false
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
