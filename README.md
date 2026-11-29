# Tray Port Forwarder

A small macOS menu bar app for managing SSH local port forwards. Each tunnel
is a saved `ssh -L` command you can switch on and off from the menu bar.

## Features

- Forward a local port to a remote TCP `host:port` or to a remote Unix socket
- Start and stop tunnels with a toggle; ssh errors are shown on the tunnel's row
- Add, edit, clone and delete tunnels; several edit windows can be open at once
- Dropped connections are detected through ssh keepalives
- All tunnels are stopped when the app quits

## Requirements

- macOS 14 or later
- Xcode 16 or later to build (the Command Line Tools alone cannot compile SwiftUI)
- Key-based or agent-based SSH authentication. The app runs ssh without a
  terminal, so password and passphrase prompts are not supported, and the
  host must already be in `~/.ssh/known_hosts`.

## Build and run

```sh
swift build -c release
.build/release/PortForwarder
```

If `swift build` fails with a missing `SwiftUIMacros` plugin, point the
toolchain at Xcode:

```sh
sudo xcode-select -s /Applications/Xcode.app
```

Run the tests with `swift test`.

## How it works

Each active tunnel is one `/usr/bin/ssh` process, equivalent to:

```sh
ssh -N -L <local port>:<remote host>:<remote port> -p <ssh port> [user@]host
ssh -N -L <local port>:/path/to/remote.sock -p <ssh port> [user@]host
```

The SSH user is optional; without it ssh uses `~/.ssh/config` or your current
user name. Your ssh config applies as usual, so host aliases, jump hosts and
identity files work.

Tunnel definitions are stored in the app's user defaults.

## License

[MIT](LICENSE)
