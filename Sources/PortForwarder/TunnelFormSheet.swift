import SwiftUI

/// Form for adding a new tunnel, editing an existing one, or cloning one.
struct TunnelFormSheet: View {
    enum Mode {
        case add
        case edit(TunnelConfig)
        /// A new tunnel pre-filled from an existing one.
        case clone(TunnelConfig)
    }

    private enum DestinationKind: Hashable {
        case tcp
        case unixSocket
    }

    private let manager: TunnelManager
    private let mode: Mode
    /// The tunnel being edited; nil when adding or cloning.
    private let existing: TunnelConfig?
    private let onClose: () -> Void

    @State private var name: String
    @State private var destinationKind: DestinationKind
    @State private var remoteHost: String
    @State private var remotePort: String
    @State private var remoteSocketPath: String
    @State private var localPort: String
    @State private var sshUser: String
    @State private var sshHost: String
    @State private var sshPort: String

    init(manager: TunnelManager, mode: Mode, onClose: @escaping () -> Void) {
        self.manager = manager
        self.mode = mode
        self.onClose = onClose

        let tunnel: TunnelConfig?
        switch mode {
        case .add:
            tunnel = nil
            existing = nil
            _name = State(initialValue: "")
        case .edit(let config):
            tunnel = config
            existing = config
            _name = State(initialValue: config.name)
        case .clone(let config):
            tunnel = config
            existing = nil
            _name = State(initialValue: "\(config.name) copy")
        }
        _destinationKind = State(initialValue: tunnel?.remoteSocketPath == nil ? .tcp : .unixSocket)
        _remoteHost = State(initialValue: tunnel?.remoteHost ?? "localhost")
        _remotePort = State(initialValue: String(tunnel?.remotePort ?? 8080))
        _remoteSocketPath = State(initialValue: tunnel?.remoteSocketPath ?? "")
        _localPort = State(initialValue: String(tunnel?.localPort ?? 8080))
        _sshUser = State(initialValue: tunnel?.sshUser ?? "")
        _sshHost = State(initialValue: tunnel?.sshHost ?? "")
        _sshPort = State(initialValue: String(tunnel?.sshPort ?? 22))
    }

    private var isEditing: Bool { existing != nil }

    private var headerTitle: String {
        switch mode {
        case .add: "New Tunnel"
        case .edit: "Edit Tunnel"
        case .clone: "Clone Tunnel"
        }
    }

    private var headerIcon: String {
        switch mode {
        case .add: "plus.circle.fill"
        case .edit: "pencil.circle.fill"
        case .clone: "plus.square.fill.on.square.fill"
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: headerIcon)
                    .font(.title2)
                    .foregroundStyle(.blue)
                Text(headerTitle)
                    .font(.headline)
                Spacer()
                Button("Cancel") { onClose() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(16)

            Divider()

            Form {
                Section("General") {
                    TextField("Name", text: $name)
                        .textFieldStyle(.roundedBorder)
                }

                Section("Remote Destination") {
                    Picker("Type", selection: $destinationKind) {
                        Text("TCP").tag(DestinationKind.tcp)
                        Text("Unix Socket").tag(DestinationKind.unixSocket)
                    }
                    .pickerStyle(.segmented)

                    switch destinationKind {
                    case .tcp:
                        TextField("Host", text: $remoteHost)
                            .textFieldStyle(.roundedBorder)
                        TextField("Port", text: $remotePort)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 120)
                    case .unixSocket:
                        TextField("Path", text: $remoteSocketPath, prompt: Text("/run/service.sock"))
                            .textFieldStyle(.roundedBorder)
                    }
                }

                Section("Local Port") {
                    TextField("Port", text: $localPort)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                }

                Section("SSH Connection") {
                    TextField("User", text: $sshUser, prompt: Text("Optional"))
                        .textFieldStyle(.roundedBorder)
                    TextField("Host", text: $sshHost)
                        .textFieldStyle(.roundedBorder)
                    TextField("Port", text: $sshPort)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                if let validationError {
                    Text(validationError)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                Spacer()
                Button(isEditing ? "Save" : "Add") { save() }
                    .buttonStyle(.borderedProminent)
                    .disabled(validationError != nil)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 360, height: 540)
    }

    private func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespaces)
    }

    /// The first problem with the current input, or nil if it can be saved.
    private var validationError: String? {
        if trimmed(name).isEmpty { return "Enter a name." }

        switch destinationKind {
        case .tcp:
            let host = trimmed(remoteHost)
            if host.isEmpty || host.contains(" ") { return "Enter a remote host." }
            if TunnelConfig.parsePort(remotePort) == nil { return "Remote port must be 1–65535." }
        case .unixSocket:
            if !trimmed(remoteSocketPath).hasPrefix("/") {
                return "Socket path must be absolute, e.g. /run/service.sock."
            }
        }

        if TunnelConfig.parsePort(localPort) == nil { return "Local port must be 1–65535." }

        let user = trimmed(sshUser)
        let host = trimmed(sshHost)
        if host.isEmpty { return "Enter an SSH host." }
        // A leading "-" would be read by ssh as an option.
        if host.hasPrefix("-") || user.hasPrefix("-") || host.contains(" ") || user.contains(" ") {
            return "SSH user and host can't start with “-” or contain spaces."
        }
        if TunnelConfig.parsePort(sshPort) == nil { return "SSH port must be 1–65535." }

        return nil
    }

    private func save() {
        guard validationError == nil,
              let localPort = TunnelConfig.parsePort(localPort),
              let sshPort = TunnelConfig.parsePort(sshPort) else { return }

        let usesSocket = destinationKind == .unixSocket
        let config = TunnelConfig(
            id: existing?.id ?? UUID(),
            name: trimmed(name),
            remoteHost: trimmed(remoteHost),
            // Kept (even if unused) so switching back to TCP restores it.
            remotePort: TunnelConfig.parsePort(remotePort) ?? existing?.remotePort ?? 8080,
            localPort: localPort,
            sshUser: trimmed(sshUser),
            sshHost: trimmed(sshHost),
            sshPort: sshPort,
            remoteSocketPath: usesSocket ? trimmed(remoteSocketPath) : nil
        )

        if isEditing {
            manager.updateTunnel(config)
        } else {
            manager.addTunnel(config)
        }
        onClose()
    }
}
