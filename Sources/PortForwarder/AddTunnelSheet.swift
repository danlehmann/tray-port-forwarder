import SwiftUI

struct AddTunnelSheet: View {
    @ObservedObject var manager: TunnelManager

    @State private var name = ""
    @State private var remoteHost = "localhost"
    @State private var remotePort = "8080"
    @State private var localPort = "8080"
    @State private var sshUser = ""
    @State private var sshHost = ""
    @State private var sshPort = "22"

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Image(systemName: "plus.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.blue)
                Text("New Tunnel")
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
                Button("Add") {
                    let config = TunnelConfig(
                        name: name.isEmpty ? "Tunnel" : name,
                        remoteHost: remoteHost,
                        remotePort: Int(remotePort) ?? 0,
                        localPort: Int(localPort) ?? 0,
                        sshUser: sshUser,
                        sshHost: sshHost,
                        sshPort: Int(sshPort) ?? 22
                    )
                    manager.addTunnel(config)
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