# DeepTailRemote downstream changes

DeepTech maintains this fork of [LewisOrton/tailremote](https://github.com/LewisOrton/tailremote).
The baseline for this audit is `ad11d54`, four commits after upstream `v2.2.0`.
See [AGENTS.md](AGENTS.md) before editing or merging upstream. Keep these changes
out of upstream contributions. Never put credentials here.

**Development and distribution · 2026-12-19.** Run the [mise tasks](mise.toml)
locally as described in the [development guide](docs/DEVELOPMENT.md).
GitHub hosts releases and the Homebrew tap. All five workflows are archived
outside the active workflow directory (DS-008 through DS-010).

Follow upstream wherever possible. Keep the smallest necessary fork changes
and record their rationale and verification here. **Implemented locally**
describes code in the working tree. **Verified** covers only the checks
listed. Keep retired decisions with their historical evidence.

| Local task | Purpose | Registry |
|---|---|---|
| `mise run test` | Local checks | DS-011 |
| `mise run dev` | Build and launch the debug app from the checkout | DS-002, DS-011 |
| `mise run release` | Test, sign, notarize and upload a GitHub draft | DS-002, DS-005, DS-011 |
| `mise run publish` | Verify and publish that draft, then update the tap | DS-003, DS-011 |

## Audit index · 2026-12-23

The original 17 packaging decisions are listed below. DS-008 through DS-011
cover automation. DS-012 through DS-014 cover the accepted Mac interface,
browser routing and Remote Unlock controls. Live release and cask installation remain unverified.

| # | Decision | Registry |
|---|---|---|
| 1 | Install `DeepTailRemote.app` | DS-004 |
| 2 | Mount the DMG as `DeepTailRemote` | DS-004 |
| 3 | Name app archives and installers `DeepTailRemote-X.Y.Z-…` | DS-004, DS-005 |
| 4 | Use DeepTailRemote in CLI help, diagnostics and permission instructions | DS-004 |
| 5 | Brand the viewer, connected browser tab and translated messages | DS-004 |
| 6 | Set the web manifest name and short name to DeepTailRemote | DS-004 |
| 7 | Create virtual monitors as `DeepTailRemote Display` | DS-004 |
| 8 | Install the new app, CLI symlink and daemon reference through the tap | DS-003 |
| 9 | Direct installation guides and all eight translations to DeepTech | DS-007 |
| 10 | Use the D and pointer icon across native, web and documentation assets | DS-004 |
| 11 | Read the update manifest from the fork's latest release | DS-005 |
| 12 | Start at version `2.2.0`, downstream build `1` | DS-005 |
| 13 | Require DeepTech signing identities before signing | DS-002 |
| 14 | Share the tag, build and artifact format between packaging, GitHub Releases and Homebrew | DS-003, DS-005 |
| 15 | Isolate the macOS privileged daemon and socket | DS-006 |
| 16 | Separate settings from upstream on each platform | DS-006 |
| 17 | Point installation and troubleshooting agents to the fork | DS-007 |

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
Release requires Developer ID Application. The DeepTech
[Account Holder](https://developer.apple.com/help/account/certificates/create-developer-id-certificates)
must issue it. When using a signing request, import the issued certificate
on the Mac that holds the matching private key. A missing, ambiguous, ad hoc or
wrong-team selection stops the build. The signed app must also satisfy the
bundle ID and team requirement. No fallback to an installed app or personal team.

`mise run dev` calls [build.sh](macos/build.sh) with `--debug`.
Set `SIGN_IDENTITY` to the development fingerprint if needed. Unset it before
a release or supply the full Developer ID Application identity name.
[release.sh](macos/release.sh) requires an unambiguous signing identity and
a Keychain notarization profile. It checks the hardened runtime, timestamp,
team, stapling and Gatekeeper assessments. Use `NOTARY_PROFILE` to override
the local profile name `deeptailremote`. Signing keys stay in Keychain.
GitHub authentication for drafts and publication uses the local `gh` CLI.

**Verified.** A personal identity was rejected. The local Apple Development
build passed strict verification. The [release tests](tests/macos/test_release_contract.py)
cover the manifest and simulated signing, notarization and failure paths.
Live Developer ID signing and notarization remain untested.

**Retire** when distribution ends or a replacement process enforces the same
publisher checks. Revisit the team only for a deliberate publisher transfer.

## DS-003 — Homebrew publication

**Implemented locally · 2026-12-19 · Fork only**

Keep publication under local control. The former [dispatch workflow](.github/disabled-workflows/update-homebrew.yml)
is archived. The [local release helper](scripts/local_release.py) uses the
trusted `scripts/update_cask.rb` from a sibling checkout of
[homebrew-tap](https://github.com/DeepTechSolutionsLLC/homebrew-tap) or
`HOMEBREW_TAP_DIR`. It generates the cask in a temporary directory using the
current remote version. The updater rejects downgrades, conflicting checksums
for the same build and unexpected URLs.

Before publishing, verify the GitHub digests, local checksums, update manifest,
DMG and app signatures, Gatekeeper, DeepTech team, bundle ID and versions.
After publication, update only `Casks/deep-tailremote.rb` on the tap's `main`
via the Contents API, using the existing file SHA when present. An unchanged
cask needs no write. Rerun `mise run publish` to retry a failed tap update
from the same release files. No repository dispatch is needed.

**Verified.** The earlier updater suite passed 9 tests with 103 assertions.
See DS-011 for local publication checks. A real tap update and installation
remain untested.

The old upstream cask and its managed Brewfile entry were removed.
The earlier debug installation used [install.sh](macos/install.sh). Before
switching to Brew, quit the app and retire its user-local copy and CLI link to avoid duplicate bundle
IDs and conflicting links. Live cask installation and upgrade await
a signed release. Add the new cask to the managed Brewfile after the switch.

**Retire** when another publisher updates the tap or Homebrew support ends.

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
tests passed 2,821 checks compiled on macOS. See DS-008 for native Windows
and Linux CI results. Physical phones, previously installed web apps, virtual display creation,
mounted release DMG and visual review in every locale remain untested.

**Retire** if the product returns to upstream branding. Update DS-003 and
DS-005 together and verify package discovery, menu labels and links.

## DS-005 — Versions and updates

**Implemented locally · 2026-12-19 · Fork only**

Prevent incompatible upstream update offers. The old development build reported
2.0.0 and advertised upstream 2.2.0. Base the initial fork version on
[the upstream changelog](CHANGELOG.md) and track downstream rebuilds separately.

| Field | First build example |
|---|---|
| Marketing version / CFBundleShortVersionString | `2.2.0` |
| CFBundleVersion | `1` |
| GitHub tag | `v2.2.0-build.1` |
| Homebrew version | `2.2.0,1` |
| macOS installer and update archive | `DeepTailRemote-2.2.0-arm64.dmg` and `DeepTailRemote-2.2.0-arm64.zip` |

Set both fields in [Info.plist](macos/Packaging/Info.plist) before releasing.
The local tasks use the committed values for the tag, asset names, manifest
and cask. DS-011 replaces the former workflow inputs and plist stamping.
Keep both versioned files and stable aliases with `SHA256SUMS.txt`.

[generate-latest-json.mjs](scripts/generate-latest-json.mjs) produces
`latest.json` for the tagged assets with SHA-256 values. Local packaging uses
Node.js and the macOS-only mode. Publish the ZIP and manifest alongside the
DMG in the same stable release. [macOS](macos/Sources/TailRemote/Updater.swift),
[Windows](windows/host/updater/Updater.h) and [Linux](linux/src/host/tr_update.h)
read [the fork manifest](https://github.com/DeepTechSolutionsLLC/deep-tailremote/releases/latest/download/latest.json).
The endpoint is unavailable until publication. [Linux](linux/src/host/tr_update.c)
requires a trusted fork package URL and skips macOS-only releases.

Use Homebrew for cask upgrades. In-app updates compare marketing versions.
Increment X.Y.Z to offer an in-app upgrade. Increasing only N distinguishes
a rebuild in Homebrew. Never reuse a published tag for different bytes.

**Verified.** Workflow lint, mock release gates, a generated manifest with the
expected ZIP digest and URL, invalid tag rejection, and 157 macOS host tests
passed. The Linux updater test passed 132 checks compiled on macOS. Live
manifest downloads, a complete release and an installed upgrade remain pending.

**Retire** when a replacement distribution mechanism covers versions, verified
assets and rollback checks without relying on upstream's identity.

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
[issue templates](.github/ISSUE_TEMPLATE) and [PR template](.github/PULL_REQUEST_TEMPLATE.md)
identify the fork. DS-009 supersedes the automatic PR message. CLI and
troubleshooting links in the native apps and viewer use the fork's guide.
Historical results, licenses, contributor credits and
upstream resources remain attributed to their original source.

**Verified.** Checked all nine README installation sections, CLI help and guide
links locally. The macOS instructions now use the DS-011 tasks.

**Retire** when installation and support return to upstream or a
replacement guide covers the same fork-specific steps.

## DS-008 — Archive all GitHub workflows

**Implemented locally · 2026-12-19 · Fork only**

Keep GitHub Actions out of the local release process and avoid automatic
runner charges. The earlier selective trigger and macOS-only workflow edits
are superseded. Preserve the four [upstream workflows](.github/disabled-workflows)
byte for byte under their original names outside `.github/workflows/`.
The fifth file, `update-homebrew.yml`, is the fork's inactive DS-003 reference.
It has no upstream counterpart.

**Verified.** Compared the four archived files with `upstream/main` at
`ad11d54`. [Release tests](tests/macos/test_release_contract.py) check the
archive and guard against active workflows. Before archiving, the
[Linux host job](https://github.com/DeepTechSolutionsLLC/deep-tailremote/actions/runs/50370268471/job/155395263987)
passed. The [Windows build](https://github.com/DeepTechSolutionsLLC/deep-tailremote/actions/runs/50370268265)
passed tests but exceeded the installer size budget. This remains unresolved.

**Retire** only when hosted automation is deliberately restored. During
upstream merges, mirror workflow changes in the archive and check that the
active directory stays absent. Upstream release and moderation policies
require review before any reactivation.

## DS-009 — Keep external pull requests open for review

**Implemented locally · 2026-12-19 · Fork only**

The [upstream auto-close workflow](.github/disabled-workflows/close-prs.yml)
is archived unchanged. Its comment, close and lock steps stay inactive.
The [PR template](.github/PULL_REQUEST_TEMPLATE.md), [issue forms](.github/ISSUE_TEMPLATE),
[README](README.md) and [translations](docs/i18n) describe the fork's policy.

**Verified.** External [PR #1](https://github.com/DeepTechSolutionsLLC/deep-tailremote/pull/1)
merged after archiving the workflow. DS-008 checks its location.

**Retire** if upstream drops the automation and the guidance converges.

## DS-010 — Blacksmith runner sizes

**Inactive · Superseded by DS-008 and DS-011 · Fork only**

[PR #1](https://github.com/DeepTechSolutionsLLC/deep-tailremote/pull/1)
moved macOS jobs to Blacksmith after GitHub runner allocation failures.
[PR #2](https://github.com/DeepTechSolutionsLLC/deep-tailremote/pull/2)
moved Linux and Windows too. The final hosted configuration (`f277faf`)
used 2 vCPUs on Linux and Windows and 6 vCPUs on macOS. The archived YAML
omits these overrides and the Blacksmith checkout substitutions. Removed
the fork-only Actionlint runner configuration. No provider account settings
were changed.

**Historical verification.** [CI run #5](https://github.com/DeepTechSolutionsLLC/deep-tailremote/actions/runs/50383115830)
passed on the smaller runners. The manual builds and release path were
untested at these sizes. Reassess cost and access before reintroducing
hosted runners. Leave the archived upstream files unchanged.

## DS-011 — Local mise tasks

**Implemented locally · 2026-12-19 · Fork only**

Use [mise.toml](mise.toml) as the entry point. Keep the edit-run cycle
short and preserve any installed copy. `mise run dev` prepares Mbed TLS,
builds with [build.sh](macos/build.sh) and opens `macos/.build/DeepTailRemote.app`
without testing, installing or relinking the CLI. Quit DeepTailRemote first
because [the app](macos/Sources/TailRemote/CLI.swift) activates an existing
instance with the same bundle ID. The [development guide](docs/DEVELOPMENT.md),
[README](README.md) and [translations](docs/i18n) use this single command.
Run tests separately with `mise run test`. Release builds still require
tests before [packaging](macos/release.sh). Keep GitHub
and tap operations in [local_release.py](scripts/local_release.py).

Drafts require a clean checkout of the fork's remote `main` commit and an
unused DS-005 tag. Review the draft and keep `macos/dist/` intact until
publication succeeds. See [the release guide](docs/DEVELOPMENT.md#packaging--notarization-macos-release)
for prerequisites and recovery. Local tests do not perform hosted artifact
attestation, platform-specific Windows/Linux builds or the UI smoke run.

**Verified locally.** With the installed app running, `mise run dev` stopped
before building. With the running-app check and `open` simulated, it built
and signed the real debug app, passed strict signature verification and
targeted the checkout bundle. The installed app and CLI link were unchanged.
A release dry run retained the test step.

**2026-12-23 follow-up.** [build.sh](macos/build.sh) now asks xcrun for
the macOS SDK explicitly. The previous implicit lookup used a missing
Command Line Tools SDK. The signed debug GUI launched from the checkout
and passed the checks in DS-012. This build fix is suitable for upstream.
Retire it once upstream handles explicit SDK selection on this setup.

Earlier, `mise run test` passed 168 Swift, 125 JavaScript and
13 Python tests. The [publication tests](tests/macos/test_local_release.py)
cover mismatched artifacts, rejected drafts and recovery from a tap write
failure. A temporary mise fixture exercised the real tap updater with
simulated signing and GitHub steps. A failed test blocked release,
altered assets blocked publication, and a repeat publish left the cask
unchanged. No live draft, notarization, publication or tap write was attempted.

**Retire** when upstream tooling covers the same test gates, DeepTech
packaging, GitHub draft review and tap publication. Recheck DS-002,
DS-003 and DS-005 before replacing these tasks.

## DS-012 — Mac sharing panel, device cards and Settings

**Accepted · 2026-12-23 · UX-01, UX-10, UX-11**

Keep sharing, local access controls and remote connection actions visible
together. [Layout B](docs/main-page-wireframes.html) puts sharing beside
a scrollable list of cards. At 540 points or less, or while permissions
are missing, sharing moves above the list. Resolve actions by device ID
on refresh. Settings uses the same window. The appearance preference
defaults to System and supports Light and Dark.

**Scope.** See [the UX log](docs/VIEWER-PROPOSALS.md) and
[Mac UI sources](macos/Sources/TailRemote/UI). HubWorkspace.swift,
DeviceOutline.swift, HubShareCards.swift, HubViewModel.swift, MainWindow.swift,
MainWindowController.swift, MainWindowComponents.swift and MainWindowControls.swift
implement the home screen. SettingsWindow.swift, ViewerBrowser.swift,
AppLanguageStrings.swift and [App.swift](macos/Sources/TailRemote/App.swift)
handle preferences, localization and navigation. HostController.swift
checks whether a battery is installed before identifying a Mac as a laptop.

**Verified on m4mini for DS-012 through DS-014.** `mise run test` passed
188 Swift, 125 JavaScript and 13 Python tests plus web minification.
The signed debug build passed strict signature verification, GUI smoke and
240 fuzz steps. A separate debug run passed 400 steps. The
[GUI harness](macos/Sources/TailRemote/UI/UITestHarness.swift) checked
placement at 740 and 500 points. [HubWorkspaceTests](macos/Tests/HostHTTPServerTests/HubWorkspaceTests.swift)
covered the breakpoint, reordered cards and invalidated QR codes.
Physical phone scanning remains unverified.

**Upstream and retirement.** Keep the layout as a fork preference.
Offer independent fixes separately. Retire this entry if equivalent
upstream controls replace the local implementation and pass compact,
permission, appearance and card action checks.

## DS-013 — Mac viewer browser selection

**Accepted · 2026-12-23 · UX-03**

Allow copying a peer link independently of Connect. Honor the system HTTPS
handler by default and remember an explicit browser by bundle ID across
launches. Limit optional viewer reuse to the chosen browser. If the browser
is missing, ask for reselection before opening the link.

**Scope and verification.** [ViewerBrowser.swift](macos/Sources/TailRemote/UI/ViewerBrowser.swift),
App.swift and the DS-012 controls share one preference. In the DS-012 run,
[ViewerBrowserTests](macos/Tests/HostHTTPServerTests/ViewerBrowserTests.swift)
and [SettingsTests](macos/Tests/HostHTTPServerTests/SettingsTests.swift)
covered routing, preferences and isolated pasteboards. Live browser launch
and Accessibility-based reuse with a real peer remain unverified.

**Upstream and retirement.** Suitable for an independent upstream proposal.
Retire after equivalent upstream routing preserves saved choices and passes
copy, missing-browser and reuse checks.

## DS-014 — Remote Unlock installation and peer status

**Accepted · 2026-12-23 · UX-02, UX-09**

Make the privileged service change explicit. The local switch and Settings
require confirmation to install or remove the DS-006 daemon. Keep Launch at
Login separate. Show read-only service registration on peer cards so users
can distinguish enabled, disabled, pending approval and unknown. Older,
offline and unrecognized reports yield unknown. Registration does not
establish that a Mac can be unlocked.

**Scope and verification.** [HostController.swift](macos/Sources/TailRemote/HostController.swift)
adds `remoteUnlockStatus` to non-direct device discovery. The LAN / VPN
endpoint omits it. [PeerDiscovery.swift](macos/Sources/TailRemote/PeerDiscovery.swift),
[PrivilegedInputDaemon.swift](macos/Sources/TailRemote/Platform/PrivilegedInputDaemon.swift)
and the DS-012 UI handle reporting and presentation. The DS-012 tests
covered response compatibility, endpoint scope, simulated service changes,
stale confirmations and failures. The local endpoint reported enabled.
Live registration changes, two-Mac status updates, locked sessions,
login-window and reboot access remain unverified.

**Upstream and retirement.** Propose the optional field and confirmation
flow separately from fork identifiers. Retire when upstream offers
equivalent behavior and mixed-version tests pass. Preserve DS-006 isolation.
