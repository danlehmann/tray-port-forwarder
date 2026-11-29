import SwiftUI

class SheetWindow {
    static let shared = SheetWindow()

    private var window: NSWindow?
    private let delegate = SheetWindowDelegate()

    enum SheetType {
        case add(manager: TunnelManager)
        case edit(tunnel: TunnelConfig, manager: TunnelManager)
    }

    func show(type: SheetType) {
        if let existing = window {
            existing.makeKeyAndOrderFront(nil)
            existing.becomeKey()
            return
        }

        let contentView: AnyView
        switch type {
        case .add(let manager):
            contentView = AnyView(AddTunnelSheet(manager: manager))
        case .edit(let tunnel, let manager):
            contentView = AnyView(EditTunnelSheet(tunnel: tunnel, manager: manager))
        }

        let hosting = NSHostingController(rootView: contentView)
        let win = NSWindow(contentViewController: hosting)
        win.title = "Port Forwarder"
        win.styleMask = [.titled, .closable]
        win.isReleasedWhenClosed = false
        win.level = .floating
        win.delegate = delegate
        win.center()
        win.setContentSize(NSSize(width: 380, height: 500))
        win.makeKeyAndOrderFront(nil)
        win.becomeKey()
        NSApp.activate(ignoringOtherApps: true)

        self.window = win
    }

    func close() {
        guard let win = window else { return }
        window = nil
        win.close()
    }
}

final class SheetWindowDelegate: NSObject, NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        SheetWindow.shared.close()
    }
}