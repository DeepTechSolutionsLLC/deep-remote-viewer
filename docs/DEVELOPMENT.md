# Development, Packaging & Testing

This document covers building DeepTailRemote from source, signing/notarizing macOS releases, and running end-to-end tests.

---

## Build from Source

### macOS
Use Xcode and CMake on Apple Silicon (macOS 13 or later). Install an Apple Development identity for DeepTech team `SSA24RBZUK` in Keychain. Set `SIGN_IDENTITY` to its fingerprint if more than one matches.

```sh
./tailrtc/scripts/build_mbedtls_min.sh
CONFIGURATION=debug ./macos/install.sh
open ~/Applications/DeepTailRemote.app
```

This builds `DeepTailRemote.app`, installs it to `~/Applications/DeepTailRemote.app`, and symlinks the CLI to `/opt/homebrew/bin/tailremote`.

Settings are persisted in `~/Library/Application Support/DeepTailRemote/settings.json`.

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
TAILREMOTE_WEBRTC_LOCAL_PATH=/path/to/WebRTC.xcframework swift test --package-path macos
```

---

## Packaging & Notarization (macOS Release)

Set both version fields in [Info.plist](../macos/Packaging/Info.plist). Use Node.js, esbuild and a unique DeepTech Developer ID Application identity. See [the release contract](../DOWNSTREAM.md#ds-005--versions-and-updates).

```sh
# One-time setup for Apple notarization credentials
xcrun notarytool store-credentials deeptailremote \
  --apple-id <your-apple-id> \
  --team-id SSA24RBZUK \
  --password <app-specific-password>

# Build, sign with hardened runtime, notarize, and staple
NOTARY_PROFILE=deeptailremote ./macos/release.sh
```

The script prints the tag. Attach the matching `DeepTailRemote-X.Y.Z-arm64.dmg`, ZIP and `latest.json` from `macos/dist/` to that draft in `DeepTechSolutionsLLC/deep-tailremote`. Verify the artifacts and publish as the latest stable release. Check both the Homebrew dispatch and resulting tap commit. Only the fork uses these instructions.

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
