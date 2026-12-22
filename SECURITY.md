# Security Policy

## Security Model

Deep Remote Viewer is designed around peer-to-peer, end-to-end encrypted remote access:

- **Tailscale mode (default)**: All signaling and media run directly over your private Tailscale WireGuard tailnet via Tailscale Serve HTTPS (`7443`) and WebRTC DTLS/SRTP, with no third-party relay servers and no Deep Remote Viewer account.
- **LAN / VPN mode**: Serves the web UI, authentication, and signaling over plain HTTP (no built-in TLS) using a host-generated access token, per-IP rate limiting, and `HttpOnly`/`SameSite` session cookies, with WebRTC DTLS/SRTP for media and data. Transport protection for HTTP authentication and signaling depends on your trusted LAN or encrypted VPN/mesh tunnel—do not expose the LAN / VPN port directly to the public internet or untrusted networks.
- **Privileged input (Remote Unlock)**: Uses a minimal local-only helper (`SMAppService` LaunchDaemon on macOS, Windows Service on Windows) that accepts input only from the authenticated local host process.

## Release Integrity & Privacy

- [Deep Remote Viewer releases](https://github.com/DeepTechSolutionsLLC/deep-remote-viewer/releases) use the [local release process](docs/DEVELOPMENT.md). On macOS verify the team `SSA24RBZUK`, identifier `solutions.deeptech.remoteviewer` and Gatekeeper assessment. Local development builds are for testing.

- Deep Remote Viewer collects zero telemetry, analytics, or user data. All video, audio, and input stays peer-to-peer on your own network.

## Supported Versions

Security fixes are released for the latest version of Deep Remote Viewer.

| Version | Supported |
| :--- | :--- |
| Latest release | Yes |
| Older releases | No (please update to the latest release) |

## Crash Dump & Diagnostic Privacy

- **Do not attach `.dmp` process/memory dumps or public cloud-drive dump links to public GitHub issues**, as memory dumps may contain private paths, clipboard contents, or session data.
- For public bug reports, share only redacted `drv status` output, `Copy for AI` diagnostics, or plain-text stack traces.
- Keep raw crash dumps private. Share only redacted diagnostics with the appropriate maintainer.

## Reporting a Vulnerability

**Please do not report security vulnerabilities through public GitHub issues.**

Report suspected vulnerabilities privately to DeepTech maintainers. Keep exploit details and access tokens out of public issues.

Please include:
- A clear description of the vulnerability and potential impact
- Steps to reproduce or a minimal proof of concept
- Affected platform (macOS, Windows, Linux / Omarchy, or Web viewer) and Deep Remote Viewer version
