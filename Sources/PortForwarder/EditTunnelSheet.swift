import SwiftUI

struct EditTunnelSheet: View {
    @ObservedObject var manager: TunnelManager

    let tunnel: TunnelConfig

    @State private var name: String
    @State private var remoteHost: String
    @State private var remotePort: String
    @State private var localPort: String
    @State private var sshUser: String
    @State private var sshHost: String
    @State private var sshPort: String

    init(tunnel: TunnelConfig, manager: TunnelManager) {
        self.tunnel = tunnel
        self.manager = manager
        self._name = State(initialValue: tunnel.name)
        self._remoteHost = State(initialValue: tunnel.remoteHost)
        self._remotePort = State(initialValue: String(tunnel.remotePort))
        self._localPort = State(initialValue: String(tunnel.localPort))
        self._sshUser = State(initialValue: tunnel.sshUser)
        self._sshHost = State(initialValue: tunnel.sshHost)
        self._sshPort = State(initialValue: String(tunnel.sshPort))
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "pencil.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
                Text("Edit Tunnel")
                    .font(.headline)
                Spacer()
                Button("Cancel") { close() }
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
                    TextField("Host", text: $remoteHost)
                        .textFieldStyle(.roundedBorder)
                    TextField("Port", text: $remotePort)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                }

                Section("Local Port") {
                    TextField("Port", text: $localPort)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 120)
                }

                Section("SSH Connection") {
                    TextField("User", text: $sshUser)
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
                Spacer()
                Button("Save") {
                    let updated = TunnelConfig(
                        id: tunnel.id,
                        name: name.isEmpty ? "Tunnel" : name,
                        remoteHost: remoteHost,
                        remotePort: Int(remotePort) ?? 0,
                        localPort: Int(localPort) ?? 0,
                        sshUser: sshUser,
                        sshHost: sshHost,
                        sshPort: Int(sshPort) ?? 22,
                        isActive: tunnel.isActive
                    )
                    manager.updateTunnel(updated)
                    close()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.isEmpty || sshHost.isEmpty || sshUser.isEmpty)
                .keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 360, height: 480)
    }

    private func close() {
        SheetWindow.shared.close()
    }
}