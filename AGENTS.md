# Working on Deep Remote Viewer (DRV)

DeepTech maintains DRV as an independent remote desktop application. Prioritize
reliable connections, usability and maintainable features. Measure package sizes
for diagnostics without imposing a fixed installer budget.

## Core engine maintenance

Use [LewisOrton/tailremote](https://github.com/LewisOrton/tailremote) as a
source of selected engine fixes. The shared starting point is
`ad11d54aa2bdca07dc7a1bf3186b5a1128c199a8`. Keep this reference here only.
There is no permanent upstream remote, fork-wide diff or patch registry.

- Fetch a candidate by URL without tags and inspect its changes and dependencies.
  Focus on TailRTC, TailHTTP, TailOpus and the corresponding host adapters.
  Keep existing engine names, interfaces and file boundaries where practical.
- Port only the relevant fixes. Keep the source commit and attribution in
  the change description. Preserve AGPL and third-party notices. Leave
  upstream UI, packaging, CI, release policy and distribution settings out.
- Check protocol and API compatibility across the three hosts and the browser.
  The wire value `service: "tailremote"` identifies compatible peers. Keep it
  stable unless a coordinated protocol migration includes older devices.
- Run engine tests, affected host tests and browser tests. Check audio and
  video, input, clipboard, connection recovery and mixed versions as relevant.
  Report which platforms and scenarios were actually exercised.

## Product identity

- Use **Deep Remote Viewer** in user-facing text and **DRV** in compact UI.
  Use `Deep Remote Viewer.app`, executable and Swift target `DeepRemoteViewer`,
  CLI `drv`, repository and Homebrew cask `deep-remote-viewer`.
- Keep `solutions.deeptech.remoteviewer`, its `.daemon` service, the signed
  peer check and `/var/run/deep-remote-viewer/input.sock` in sync. Never
  silently transfer credentials, permission grants or privileged registrations.
- Keep the host, browser, translations, packaging and support documentation
  consistent. Ship translations from the same host as the viewer.

### macOS development identity

- Build **Deep Remote Viewer Dev** with `--debug`. Use `drv-dev` in the checkout
  and `solutions.deeptech.remoteviewer.dev` with its own daemon and socket.
  Keep the shared executable name. Use [AppIdentity](macos/Sources/DeepRemoteViewer/AppIdentity.swift)
  for runtime names, ports, cookie and storage paths. Keep packaging in sync.
- Allow both builds to run together. Keep login registration opt-in and the
  release updater disabled in Dev. Homebrew and release assets use production
  only. Verify both local hosts with the [paired smoke test](tests/macos/dual_host_smoke.py)
  after changing identity or networking. See [development](docs/DEVELOPMENT.md).

## macOS interface

Follow [layout B](docs/main-page-wireframes.html) for the home screen and
[Settings](docs/mac-redesign-wireframe.html) for preferences. Use the
[UX log](docs/VIEWER-PROPOSALS.md) for proposals, tests and user acceptance.
Keep local verification separate from publication. Cover compact and wide
windows, permission changes, localization, keyboard access and stale peer data.

## Development and distribution

- Follow the [development guide](docs/DEVELOPMENT.md). Use `mise run test`
  for local checks and `mise run dev` to build and launch from `macos/.build`
  without installing or running tests. Keep GitHub Actions disabled.
- Sign only with DeepTech team `SSA24RBZUK`. Use Apple Development for debug
  and Developer ID Application for distribution. Keep signing credentials in
  Keychain and out of source control.
- Keep plist versions, release tags, artifact names, checksums, `latest.json`
  and the Homebrew tap consistent. Use DeepTech release sources exclusively.
- Run release operations only when explicitly requested. `mise run release`
  tests, signs and notarizes locally and uploads a GitHub draft. `mise run publish`
  verifies and publishes the draft and updates the tap. Neither is a test command.
