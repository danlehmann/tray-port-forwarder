import SwiftUI

/// Manages the tunnel form windows. Several can be open at once; each tunnel
/// has at most one edit window.
final class SheetWindow: NSObject, NSWindowDelegate {
    static let shared = SheetWindow()

    private var windows: [NSWindow] = []
    private var editWindows: [UUID: NSWindow] = [:]
    private var cascadePoint = NSPoint.zero

    enum SheetType {
        case add(manager: TunnelManager)
        case edit(tunnel: TunnelConfig, manager: TunnelManager)
        case clone(tunnel: TunnelConfig, manager: TunnelManager)
    }

    func show(type: SheetType) {
        // Editing a tunnel that already has a window just brings it forward.
        if case .edit(let tunnel, _) = type, let existing = editWindows[tunnel.id] {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 540),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        let onClose: () -> Void = { [weak win] in win?.close() }

        let form: TunnelFormSheet
        switch type {
        case .add(let manager):
            form = TunnelFormSheet(manager: manager, mode: .add, onClose: onClose)
            win.title = "New Tunnel"
        case .edit(let tunnel, let manager):
            form = TunnelFormSheet(manager: manager, mode: .edit(tunnel), onClose: onClose)
            win.title = "Edit \(tunnel.name)"
            editWindows[tunnel.id] = win
        case .clone(let tunnel, let manager):
            form = TunnelFormSheet(manager: manager, mode: .clone(tunnel), onClose: onClose)
            win.title = "Clone \(tunnel.name)"
        }

        win.contentViewController = NSHostingController(rootView: form)
        win.setContentSize(NSSize(width: 360, height: 540))
        win.isReleasedWhenClosed = false
        win.level = .floating
        win.delegate = self

        // Offset each additional window so they don't sit exactly on top of
        // one another.
        if windows.isEmpty {
            win.center()
            cascadePoint = win.cascadeTopLeft(from: .zero)
        } else {
            cascadePoint = win.cascadeTopLeft(from: cascadePoint)
        }

        windows.append(win)
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Closes the edit window for a tunnel, if one is open.
    func closeEditor(for id: UUID) {
        editWindows[id]?.close()
    }

    func windowWillClose(_ notification: Notification) {
        guard let win = notification.object as? NSWindow else { return }
        windows.removeAll { $0 === win }
        editWindows = editWindows.filter { $0.value !== win }
    }
}
