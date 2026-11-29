import Foundation

struct TunnelConfig: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var remoteHost: String
    var remotePort: Int
    var localPort: Int
    var sshUser: String
    var sshHost: String
    var sshPort: Int
    /// When set, the tunnel forwards to this Unix socket on the remote side
    /// instead of `remoteHost:remotePort`.
    var remoteSocketPath: String?

    /// The remote end of the forward, as shown in the UI.
    var forwardTarget: String {
        remoteSocketPath ?? "\(remoteHost):\(remotePort)"
    }

    /// `user@host`, or just `host` when no user is set (ssh then uses
    /// ~/.ssh/config or the current user).
    var sshDestination: String {
        sshUser.isEmpty ? sshHost : "\(sshUser)@\(sshHost)"
    }

    var sshArguments: [String] {
        let target: String
        if let remoteSocketPath {
            target = remoteSocketPath
        } else if remoteHost.contains(":") && !remoteHost.hasPrefix("[") {
            // IPv6 literals must be bracketed in a forward spec.
            target = "[\(remoteHost)]:\(remotePort)"
        } else {
            target = "\(remoteHost):\(remotePort)"
        }

        return [
            "-N",
            "-L", "\(localPort):\(target)",
            "-p", "\(sshPort)",
            "-o", "ExitOnForwardFailure=yes",
            // No terminal is attached, so fail instead of waiting on a prompt.
            "-o", "BatchMode=yes",
            "-o", "ConnectTimeout=10",
            // Detect connections that died silently (sleep, network change).
            "-o", "ServerAliveInterval=15",
            "-o", "ServerAliveCountMax=3",
            sshDestination
        ]
    }

    /// Parses a TCP port, returning nil unless it is a number in 1...65535.
    static func parsePort(_ text: String) -> Int? {
        guard let port = Int(text.trimmingCharacters(in: .whitespaces)),
              (1...65535).contains(port) else { return nil }
        return port
    }
}

class TunnelManager: ObservableObject {
    static let shared = TunnelManager()

    @Published var tunnels: [TunnelConfig] = []
    @Published var activeTunnelIDs: Set<UUID> = []
    @Published var errors: [UUID: String] = [:]

    /// Processes backing the tunnels currently shown as active.
    private var processes: [UUID: Process] = [:]
    /// Processes we asked to stop and that have not exited yet.
    private var terminating: [UUID: Process] = [:]
    /// Tunnels to launch as soon as their previous process has exited, so the
    /// new ssh does not race the old one for the local port.
    private var pendingStart: Set<UUID> = []

    private let configKey = "SavedTunnels"

    init() {
        loadTunnels()
    }

    func addTunnel(_ config: TunnelConfig) {
        tunnels.append(config)
        saveTunnels()
    }

    func removeTunnel(at index: Int) {
        let tunnel = tunnels[index]
        stopTunnel(id: tunnel.id)
        tunnels.remove(at: index)
        saveTunnels()
    }

    func updateTunnel(_ config: TunnelConfig) {
        guard let index = tunnels.firstIndex(where: { $0.id == config.id }) else { return }
        let connectionChanged = tunnels[index].sshArguments != config.sshArguments
        tunnels[index] = config
        errors[config.id] = nil
        saveTunnels()

        // A running ssh still uses the old settings; restart it so the tunnel
        // matches what the UI shows.
        if connectionChanged && activeTunnelIDs.contains(config.id) {
            stopTunnel(id: config.id)
            startTunnel(id: config.id)
        }
    }

    func startTunnel(id: UUID) {
        guard tunnels.contains(where: { $0.id == id }),
              !activeTunnelIDs.contains(id) else { return }

        errors[id] = nil
        activeTunnelIDs.insert(id)

        if terminating[id] != nil {
            pendingStart.insert(id)
        } else {
            launch(id: id)
        }
    }

    private func launch(id: UUID) {
        guard let config = tunnels.first(where: { $0.id == id }) else {
            activeTunnelIDs.remove(id)
            return
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = config.sshArguments
        process.standardInput = FileHandle.nullDevice

        let errorPipe = Pipe()
        process.standardError = errorPipe

        // Set before run() so an immediate exit cannot be missed.
        process.terminationHandler = { [weak self] proc in
            let message = Self.readError(errorPipe)
            DispatchQueue.main.async {
                self?.processDidExit(proc, id: id, message: message)
            }
        }

        do {
            try process.run()
            processes[id] = process
        } catch {
            activeTunnelIDs.remove(id)
            errors[id] = "Failed to start: \(error.localizedDescription)"
        }
    }

    private func processDidExit(_ process: Process, id: UUID, message: String) {
        if terminating[id] === process {
            // We stopped this one on purpose; not an error.
            terminating[id] = nil
            if pendingStart.remove(id) != nil {
                launch(id: id)
            }
            return
        }

        // Ignore exits of processes that are no longer the tunnel's current one.
        guard processes[id] === process else { return }

        processes[id] = nil
        activeTunnelIDs.remove(id)
        errors[id] = message.isEmpty
            ? "SSH exited with code \(process.terminationStatus)"
            : message
    }

    func stopTunnel(id: UUID) {
        pendingStart.remove(id)
        activeTunnelIDs.remove(id)
        errors[id] = nil

        if let process = processes.removeValue(forKey: id) {
            terminating[id] = process
            if process.isRunning {
                process.terminate()
            }
        }
    }

    func stopAllTunnels() {
        for id in Array(processes.keys) {
            stopTunnel(id: id)
        }
        pendingStart.removeAll()
        activeTunnelIDs.removeAll()
        errors.removeAll()
    }

    private static func readError(_ pipe: Pipe) -> String {
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        return String(data: data, encoding: .utf8)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    func toggleTunnel(id: UUID) {
        if activeTunnelIDs.contains(id) {
            stopTunnel(id: id)
        } else {
            startTunnel(id: id)
        }
    }

    private func saveTunnels() {
        if let data = try? JSONEncoder().encode(tunnels) {
            UserDefaults.standard.set(data, forKey: configKey)
        }
    }

    private func loadTunnels() {
        guard let data = UserDefaults.standard.data(forKey: configKey),
              let saved = try? JSONDecoder().decode([TunnelConfig].self, from: data) else {
            return
        }
        tunnels = saved
    }
}
