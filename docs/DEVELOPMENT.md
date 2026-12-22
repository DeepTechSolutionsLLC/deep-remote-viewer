# Development, Packaging & Testing

This document covers building Deep Remote Viewer from source, signing/notarizing macOS releases, and running end-to-end tests.

---

## LAN and VPN sessions

DRV uses its own browser cookies for direct access. After switching to DRV,
open the current host link or scan its QR code to start a new session.
The host ignores cookies from earlier apps. Browser codec capabilities are
cached separately and measured again on first use.

## Build from Source

### macOS
Run the [mise tasks](../mise.toml) from the repository root on Apple Silicon.
Use Xcode, CMake, Python 3, Node.js and mise. The first test run may fetch
Mbed TLS and the WebRTC test framework. Review the task file before trusting it.

```sh
mise run test
```

This prepares Mbed TLS, runs Swift tests, checks web minification, and runs
the JavaScript and macOS release tests. The release tests use fixtures.

To run the debug app, add an Apple Development identity for
DeepTech team `SSA24RBZUK` to Keychain. Set `SIGN_IDENTITY` to the certificate
fingerprint if several identities match. Quit only the previous Dev instance.
Production can stay open.

```sh
mise run dev
mise exec -- drv-dev status
mise exec -- drv-dev stop
```

The dev task runs [build.sh](../macos/build.sh) with `--debug` and launches
`macos/.build/Deep Remote Viewer Dev.app`. It skips tests and installation.
The checkout's mise environment adds `macos/.build/bin` for `drv-dev`.
The installed `drv` and the Homebrew cask always target production.

| macOS | Production | Development |
|---|---|---|
| App | Deep Remote Viewer | Deep Remote Viewer Dev |
| Bundle ID | `solutions.deeptech.remoteviewer` | `solutions.deeptech.remoteviewer.dev` |
| Local API | 17581 | 17582 |
| Tailscale HTTPS | 7443 | 7445 |
| LAN / VPN default | 7444 | 7446 |
| Input socket | `/var/run/deep-remote-viewer/input.sock` | `/var/run/deep-remote-viewer-dev/input.sock` |

Each app stores `settings.json` under its own name in
`~/Library/Application Support`. Leave `DRV_SETTINGS_PATH` unset unless
testing with a separate file per process. Direct access links and cookies are
independent. Use different LAN ports if overriding the defaults. Both apps
discover production peers on 7443. Open the Dev host's own link or QR code
to reach it on 7445. If that port already serves another application,
DRV reports the conflict and leaves the existing route alone.

Grant Screen Recording and Accessibility separately for Dev. Its launch at
login and Remote Unlock settings are opt-in. Its daemon label appends
`.daemon` to the Dev bundle ID. Dev never checks for or installs releases.
The apps share the physical desktop, keyboard, pointer and system clipboard.

#### Test both macOS hosts together

Quit both apps first. Both test bundles use Apple Development signing,
including the one built with production settings. These commands do not
publish, install or notarize either app.

```sh
./macos/build.sh --debug
./macos/build.sh --release --ui-test
python3 tests/macos/dual_host_smoke.py
```

The test starts both apps on loopback with temporary settings, checks CLI
routing and stops Dev while verifying production still responds. It skips
login registration, Serve configuration and saved display restoration.
Use a regular release build for distribution.

### Windows
Requires CMake 3.24+ and Visual Studio 2022 Build Tools. See [windows/README.md](../windows/README.md) for full Windows setup and build instructions:

```powershell
.\windows\build.ps1 -Architecture x64
```

### Omarchy / Arch Linux
Requires CMake, Ninja, GCC, `wayland`, `wayland-protocols`, `libpipewire`, `wl-clipboard`, and `curl`:

```sh
./tailrtc/scripts/build_mbedtls_min.sh
cmake -S linux -B linux/build -G Ninja -DCMAKE_BUILD_TYPE=Release
cmake --build linux/build
ctest --test-dir linux/build --output-on-failure
```

### Slim WebRTC Source Build (macOS Benchmark / Receiver Harness Only)
Production macOS, Windows, and Linux builds use the in-tree C `tailrtc/` engine. If you want to run the macOS head-to-head `MediaTransport` benchmark against libwebrtc M158 as a reference receiver:

```sh
# macOS: build slim WebRTC.xcframework for the reference receiver / benchmark harness
./scripts/webrtc/build-macos.sh
DRV_WEBRTC_LOCAL_PATH=/path/to/WebRTC.xcframework swift test --package-path macos
```

---

## Packaging & Notarization (macOS Release)

Release tasks run locally on the Mac. GitHub Actions stay disabled.
The app version X.Y.Z and build N produce tag `vX.Y.Z-build.N`, cask
version `X.Y.Z,N` and assets such as `DeepRemoteViewer-X.Y.Z-arm64.dmg`.
Increment the marketing version to offer in-app updates. A build-only
increment identifies a rebuild for Homebrew.

1. Set the version and positive build number in [Info.plist](../macos/Packaging/Info.plist).
   Start from a clean checkout of the published `main` commit. The tasks do not
   commit or push application changes.
2. Use a DeepTech **Developer ID Application** identity in Keychain.
   Unset a development `SIGN_IDENTITY` override. If selecting a release
   certificate explicitly, use its full name. Install esbuild for minification
   and optionally xz for the additional archive.
3. Authenticate `gh` with write access to both DeepTech repositories.
   Store notarization credentials interactively once with
   `xcrun notarytool store-credentials deep-remote-viewer`. To use another
   existing profile, set `NOTARY_PROFILE`.
4. Keep a trusted checkout of `DeepTechSolutionsLLC/homebrew-tap` at
   `../homebrew-tap` or set `HOMEBREW_TAP_DIR` to its root. Publication
   uses its Ruby updater in a temporary directory.

### Prepare a draft

```sh
mise run release --notes "Release notes"
```

Notes are optional. Tests must pass before [release.sh](../macos/release.sh)
builds, signs, notarizes and staples the app and DMG. The task uploads a draft
for the current commit with versioned files, stable aliases, SHA-256 checksums
and `latest.json`. Review it on GitHub. Keep the same checkout and
`macos/dist/` files until publication finishes.

### Publish and update Homebrew

```sh
mise run publish
```

This command makes the matching draft **public** and writes
`Casks/deep-remote-viewer.rb` directly to the tap's `main` branch via GitHub's
Contents API. It checks GitHub asset digests against the local files, verifies
the manifest, signatures, Gatekeeper assessments, team, bundle and versions,
and prepares the cask before publication. The tap updater rejects downgrades
and a changed hash for the same build.

The two GitHub writes are separate. If the tap update fails after publication,
fix the reported problem and rerun `mise run publish` with the original
artifacts and commit. It can finish the tap update without republishing.
Check the release and the resulting tap commit before testing installation.
Publishing only through the GitHub UI leaves the tap unchanged.

---

## End-to-End Tests

With a virtual display active on macOS, run the visual input fixture on the host:

```sh
swift tests/e2e/input-fixture.swift
```

On the viewer machine (Chrome + Node.js 22+):

```sh
HEADED=1 node tests/e2e/viewer.mjs "$HOST_URL/display/virtual" --fixture
```
