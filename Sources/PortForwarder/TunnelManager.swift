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
    var isActive: Bool = false

    var displayTitle: String {
        "\(name) (\(sshUser)@\(sshHost):\(localPort)→\(remoteHost):\(remotePort))"
    }

    static func == (lhs: TunnelConfig, rhs: TunnelConfig) -> Bool {
        lhs.id == rhs.id
    }
}

class TunnelManager: ObservableObject {
    static let shared = TunnelManager()

    @Published var tunnels: [TunnelConfig] = []
    @Published var activeTunnelIDs: Set<UUID> = []
    @Published var errors: [UUID: String] = [:]

    private var processes: [UUID: Process] = [:]
    private var manualStopIDs: Set<UUID> = []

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
        if let index = tunnels.firstIndex(where: { $0.id == config.id }) {
            tunnels[index] = config
            errors[config.id] = nil
            saveTunnels()
        }
    }

    func startTunnel(id: UUID) {
        guard let config = tunnels.first(where: { $0.id == id }),
              !activeTunnelIDs.contains(id) else { return }

        errors[id] = nil

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/ssh")
        process.arguments = [
            "-N",
            "-L", "\(config.localPort):\(config.remoteHost):\(config.remotePort)",
            "-p", "\(config.sshPort)",
            "-o", "ExitOnForwardFailure=yes",
            "\(config.sshUser)@\(config.sshHost)"
        ]

        let errorPipe = Pipe()
        process.standardError = errorPipe

        do {
            try process.run()
            process.terminationHandler = { [weak self] proc in
                let message = Self.readError(errorPipe)
                DispatchQueue.main.async {
                    guard let self else { return }
                    let wasManual = self.manualStopIDs.remove(id) != nil
                    self.activeTunnelIDs.remove(id)
                    self.processes.removeValue(forKey: id)
                    guard !wasManual else { return }
                    self.errors[id] = message.isEmpty
                        ? "SSH exited with code \(proc.terminationStatus)"
                        : message
                    if let index = self.tunnels.firstIndex(where: { $0.id == id }) {
                        self.tunnels[index].isActive = false
                    }
                }
            }
            processes[id] = process
            activeTunnelIDs.insert(id)

            if let index = tunnels.firstIndex(where: { $0.id == id }) {
                tunnels[index].isActive = true
            }
        } catch {
            errors[id] = "Failed to start: \(error.localizedDescription)"
            print("Failed to start tunnel: \(error)")
        }
    }

    func stopTunnel(id: UUID) {
        manualStopIDs.insert(id)
        if let process = processes[id], process.isRunning {
            process.terminate()
        }
        processes.removeValue(forKey: id)
        activeTunnelIDs.remove(id)
        errors[id] = nil

        if let index = tunnels.firstIndex(where: { $0.id == id }) {
            tunnels[index].isActive = false
        }
    }

    func stopAllTunnels() {
        manualStopIDs.formUnion(processes.keys)
        for (_, process) in processes {
            if process.isRunning {
                process.terminate()
            }
        }
        processes.removeAll()
        activeTunnelIDs.removeAll()
        errors.removeAll()

        for i in tunnels.indices {
            tunnels[i].isActive = false
        }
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