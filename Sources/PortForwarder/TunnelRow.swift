import SwiftUI

struct TunnelRow: View {
    let tunnel: TunnelConfig
    let isActive: Bool
    let failureMessage: String?
    let onToggle: () -> Void
    let onDelete: () -> Void
    let onClone: () -> Void
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Circle()
                        .fill(isActive ? Color.green : Color.red.opacity(0.7))
                        .frame(width: 10, height: 10)
                    Text(tunnel.name)
                        .font(.system(.body, weight: .semibold))
                        .lineLimit(1)
                }
                HStack(spacing: 4) {
                    Image(systemName: "arrow.right.arrow.left")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("\(tunnel.localPort) → \(tunnel.forwardTarget)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                HStack(spacing: 4) {
                    Image(systemName: "server.rack")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text("SSH: \(tunnel.sshDestination)\(tunnel.sshPort == 22 ? "" : ":\(tunnel.sshPort)")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if let failureMessage {
                    HStack(alignment: .top, spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                        Text(failureMessage)
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Spacer()

            HStack(spacing: 6) {
                Button(action: onEdit) {
                    Image(systemName: "pencil.circle")
                        .font(.system(size: 18))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Edit tunnel")

                Button(action: onClone) {
                    Image(systemName: "plus.square.on.square")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Clone tunnel")

                Button(action: onDelete) {
                    Image(systemName: "trash.circle")
                        .font(.system(size: 18))
                        .foregroundStyle(.red.opacity(0.7))
                }
                .buttonStyle(.plain)
                .help("Delete tunnel")

                Toggle("", isOn: Binding(
                    get: { isActive },
                    set: { _ in onToggle() }
                ))
                .toggleStyle(.switch)
                .labelsHidden()
                .controlSize(.small)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(isActive ? Color.green.opacity(0.08) : Color(nsColor: .controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(isActive ? Color.green.opacity(0.3) : Color.clear, lineWidth: 1)
        )
    }
}