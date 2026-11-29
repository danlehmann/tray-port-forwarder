import Foundation
import Testing
@testable import PortForwarder

private func makeConfig(
    remoteHost: String = "localhost",
    sshUser: String = "deploy",
    remoteSocketPath: String? = nil
) -> TunnelConfig {
    TunnelConfig(
        name: "Test",
        remoteHost: remoteHost,
        remotePort: 5432,
        localPort: 8443,
        sshUser: sshUser,
        sshHost: "example.com",
        sshPort: 3003,
        remoteSocketPath: remoteSocketPath
    )
}

private func forwardSpec(_ config: TunnelConfig) -> String? {
    let args = config.sshArguments
    guard let index = args.firstIndex(of: "-L") else { return nil }
    return args[index + 1]
}

@Test func tcpForward() {
    let config = makeConfig()
    #expect(forwardSpec(config) == "8443:localhost:5432")
    #expect(config.sshArguments.last == "deploy@example.com")
    #expect(config.sshArguments.contains("3003"))
}

@Test func unixSocketForward() {
    let config = makeConfig(remoteSocketPath: "/run/example/admin.sock")
    #expect(forwardSpec(config) == "8443:/run/example/admin.sock")
    #expect(config.forwardTarget == "/run/example/admin.sock")
}

@Test func ipv6RemoteHostIsBracketed() {
    #expect(forwardSpec(makeConfig(remoteHost: "::1")) == "8443:[::1]:5432")
}

@Test func emptyUserOmitsAtSign() {
    #expect(makeConfig(sshUser: "").sshArguments.last == "example.com")
}

@Test func parsePort() {
    #expect(TunnelConfig.parsePort("8080") == 8080)
    #expect(TunnelConfig.parsePort(" 22 ") == 22)
    #expect(TunnelConfig.parsePort("0") == nil)
    #expect(TunnelConfig.parsePort("65536") == nil)
    #expect(TunnelConfig.parsePort("abc") == nil)
    #expect(TunnelConfig.parsePort("") == nil)
}

@Test func decodesConfigSavedByOlderVersion() throws {
    let json = """
    [{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"Old","remoteHost":"localhost",
      "remotePort":80,"localPort":8080,"sshUser":"me","sshHost":"h","sshPort":22,"isActive":true}]
    """
    let decoded = try JSONDecoder().decode([TunnelConfig].self, from: Data(json.utf8))
    #expect(decoded.first?.remoteSocketPath == nil)
    #expect(decoded.first?.forwardTarget == "localhost:80")
}
