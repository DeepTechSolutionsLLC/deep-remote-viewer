# DeepTailRemote downstream changes

DeepTech maintains this fork of [LewisOrton/tailremote](https://github.com/LewisOrton/tailremote).
The baseline for this audit is `ad11d54`, four commits after upstream `v2.2.0`.
See [AGENTS.md](AGENTS.md) before editing or merging upstream. Keep these changes
out of upstream contributions. Never put credentials here.

**Implemented locally** means code exists in the working tree. **Verified** refers
only to the checks listed below. **Released** requires publication. Keep retired
entries and link the replacement when an upstream change supersedes a patch.

## DS-001 — macOS bundle identifier

**Implemented locally · 2026-12-18 · Fork only**

Keep `solutions.deeptech.tailremote` distinct from upstream `com.reddawn.tailremote`.
[Info.plist](macos/Packaging/Info.plist) declares it. [CLI.swift](macos/Sources/TailRemote/CLI.swift),
[UpdaterTypes.swift](macos/Sources/TailRemote/UpdaterTypes.swift) and the
[swap helper](macos/Sources/TailRemote/Updater.swift) use it for process discovery
and update validation. [install.sh](macos/install.sh) checks the destination ID.
DS-004 supersedes the original decision to retain the upstream bundle filename.

**Verified.** Strict signature verification on the installed app matched the ID
and DeepTech team. [UpdaterInstallTests.swift](macos/Tests/HostHTTPServerTests/UpdaterInstallTests.swift)
rejected an upstream bundle and preserved the original target. The installed CLI
stopped the correct host and reported its version after relaunch. A real upgrade
and privacy permission migration remain untested.

**Retire** only after testing a change of app identity, including preferences,
login items, privacy approvals, update validation and the Homebrew transition.

## DS-002 — DeepTech macOS signing

**Implemented locally · 2026-12-18, enforced 2026-12-19 · Fork only**

Keep the publisher consistent. [build.sh](macos/build.sh) matches valid Keychain
identities to public certificates by fingerprint and checks the certificate OU
for DeepTech Solutions FZE LLC (`SSA24RBZUK`). Debug requires Apple Development.
Release requires Developer ID Application. A missing, ambiguous, ad hoc or
wrong-team selection stops the build. The signed app must also satisfy the
bundle ID and team requirement. No fallback to an installed app or personal team.

Use the existing [installer](macos/install.sh) with `CONFIGURATION=debug`.
Set `SIGN_IDENTITY` to the selected development fingerprint if necessary.
[release.sh](macos/release.sh) requires an unambiguous Developer ID Application
name and a Keychain notarization profile. It enforces release configuration,
hardened runtime, timestamp, team, stapling and Gatekeeper checks.
Local Keychain signing is the current route. The inherited CI route requires
separate credential provisioning. No signing secrets were uploaded.

**Verified.** A personal identity was rejected. The local Apple Development
build passed strict verification. The [release tests](tests/macos/test_release_contract.py)
cover the manifest and simulated signing, notarization and failure paths.
No real Developer ID build, notarization or CI signing has been tested.

**Retire** when distribution ends or a replacement process enforces the same
publisher checks. Revisit the team only for a deliberate publisher transfer.

## DS-004 — DeepTailRemote branding

**Implemented locally · Expanded 2026-12-19 · Fork only**

Use **DeepTailRemote** as one word so the installed product can be distinguished
from upstream. This replaces the earlier display-only spelling and filename
exception. Keep the `TailRemote` executable, Swift target, `tailremote` command,
`deep-tailremote` repository and cask names, protocol identifiers and upstream
attribution. Windows retains its executable, service and registry identifiers.
Arch retains the lowercase package and service names. Concurrent operation with
upstream is unsupported because the command and network ports are shared.

- [Package.swift](macos/Package.swift), [Info.plist](macos/Packaging/Info.plist),
  [build](macos/build.sh), [install](macos/install.sh), [release](macos/release.sh)
  and the [UI smoke runner](tests/macos/ui_smoke_fuzz.py) agree on the app path.
- [App.swift](macos/Sources/TailRemote/App.swift), [UI](macos/Sources/TailRemote/UI),
  [CLI](macos/Sources/TailRemote/CLI.swift), host errors, power assertions,
  [virtual displays](macos/Sources/TailRemote/Platform/PlatformDisplays.swift)
  and update messages use the new name. All nine macOS languages are covered.
- [Web](web) covers the initial page, connected title, web manifest and language
  packs. [i18n.js](web/i18n.js) also normalizes older cached and shared upstream
  CDN strings. The existing locale CDN remains in use for on-demand translations.
- [Windows](windows) covers localized UI, installer, fresh install and archive directories, shortcuts, CLI, version
  resources, firewall display names and release assets. [Linux](linux) covers
  native panel, CLI, notifications, desktop entry and package descriptions.
- The new [SVG](web/icon.svg) supplies the [macOS icon](macos/Packaging/DeepTailRemote.icns),
  [Windows icon](windows/Packaging/TailRemote.ico), [touch icon](web/icon-180.png)
  and [README logo](docs/assets/logo.png). The menu bar uses a monochrome
  drawing. [Server.swift](macos/Sources/TailRemote/Server.swift) generates
  the release touch icon from the ICNS.

**Verified.** The installed debug app passed the GUI smoke test and 500 seeded
UI actions. Confirmed the served title, connected-title code, manifest, CLI and
installed resources. Web minification and 125 JS tests passed. Windows language
tests passed 2,821 checks compiled on macOS. Native Windows and Linux builds,
physical phones, previously installed web apps, virtual display creation,
mounted release DMG and visual review in every locale remain untested.

**Retire** if the product returns to upstream branding. Update DS-003 and
DS-005 together and verify package discovery, menu labels and links.

## DS-006 — Daemon and settings isolation

**Implemented locally · 2026-12-19 · Fork only**

Keep privileged input and private settings separate from upstream. The
[daemon plist](macos/Packaging/solutions.deeptech.tailremote.daemon.plist),
[service and client](macos/Sources/TailRemote/Platform/PrivilegedInputDaemon.swift),
build script and tap agree on `solutions.deeptech.tailremote.daemon`.
The socket is `/var/run/deeptailremote/input.sock`. The executable remains
`Contents/MacOS/TailRemote --daemon`. Keep the signed peer requirement.

[SettingsStore](macos/Sources/TailRemote/DirectNetwork.swift) and
[virtual displays](macos/Sources/TailRemote/Platform/PlatformDisplays.swift)
share `~/Library/Application Support/DeepTailRemote/settings.json`.
[Windows](windows/host/SettingsStore.cpp) uses the DeepTailRemote directory
under LocalAppData. [Linux](linux/src/tr_settings.c) uses `deeptailremote`
under the XDG configuration directory. Existing explicit test overrides remain.
No automatic import of upstream network credentials or permissions.

**Verified on the development Mac.** The previous fork bundle was backed up
outside Applications. Only the existing Wake-on-LAN cache was copied into an
independent settings file. The original was retained. The signed app contains
the new plist. Screen Recording and Accessibility were initially off.

**2026-12-19 follow-up.** The user confirmed that the installed macOS
development build worked in manual testing. A separate status check on
version 2.2.0 showed Screen Recording, Accessibility and Launch at Login
enabled. The DeepTailRemote daemon was not loaded. Remote Unlock at the
Lock Screen and access after reboot remain unverified.

**Retire** after a deliberate settings migration and daemon unregistration
plan. Verify no stale daemon or socket remains before changing the label.

## DS-007 — Fork installation and support instructions

**Implemented locally · 2026-12-19 · Fork only**

Prevent people and agents from installing upstream by mistake. The
[README](README.md), [translations](docs/i18n), [development instructions](docs/DEVELOPMENT.md),
[Windows instructions](windows/README.md), [SKILL.md](SKILL.md), [security policy](SECURITY.md),
[issue templates](.github/ISSUE_TEMPLATE), [PR template](.github/PULL_REQUEST_TEMPLATE.md) and [PR message](.github/workflows/close-prs.yml)
identify the fork. CLI and troubleshooting links in the native apps and viewer
use the fork's guide. Historical results, licenses, contributor credits and
upstream resources remain attributed to their original source.

**Verified.** Checked all nine README installation sections, CLI help and guide
links locally. Published links depend on pushing the changes and publishing
the release. **Retire** when installation and support return to upstream or a
replacement guide covers the same fork-specific steps.
