import SwiftUI

struct TrayPopoverView: View {
    @StateObject private var manager = TunnelManager.shared
    @State private var hoveredTunnelID: UUID?

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            tunnelList
            Divider()
            footer
        }
        .frame(width: 360, height: 420)
    }

    private var header: some View {
        HStack {
            Image(systemName: "arrow.triangle.branch")
                .font(.title2)
                .foregroundStyle(.blue)
            Text("Port Forwarder")
                .font(.headline)
            Spacer()
            Button(action: { SheetWindow.shared.show(type: .add(manager: manager)) }) {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
            }
            .buttonStyle(.plain)
            .help("Add new tunnel")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var tunnelList: some View {
        Group {
            if manager.tunnels.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "network.slash")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("No tunnels configured")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("Click + to add your first tunnel")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(manager.tunnels) { tunnel in
                            TunnelRow(
                                tunnel: tunnel,
                                isActive: manager.activeTunnelIDs.contains(tunnel.id),
                                failureMessage: manager.errors[tunnel.id],
                                onToggle: { manager.toggleTunnel(id: tunnel.id) },
                                onDelete: {
                                    if let index = manager.tunnels.firstIndex(where: { $0.id == tunnel.id }) {
                                        manager.removeTunnel(at: index)
                                    }
                                },
                                onEdit: { SheetWindow.shared.show(type: .edit(tunnel: tunnel, manager: manager)) }
                            )
                            .onHover { isHovered in
                                hoveredTunnelID = isHovered ? tunnel.id : nil
                            }
                        }
                    }
                    .padding(12)
                }
            }
        }
        .frame(maxHeight: .infinity)
    }

    private var footer: some View {
        HStack {
            let activeCount = manager.tunnels.filter { manager.activeTunnelIDs.contains($0.id) }.count
            Image(systemName: activeCount > 0 ? "bolt.circle.fill" : "bolt.circle")
                .foregroundStyle(activeCount > 0 ? .green : .secondary)
            Text("\(activeCount) active tunnel\(activeCount != 1 ? "s" : "")")
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Button(action: { NSApplication.shared.terminate(nil) }) {
                Image(systemName: "power")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .help("Quit")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(nsColor: .controlBackgroundColor))
    }
}