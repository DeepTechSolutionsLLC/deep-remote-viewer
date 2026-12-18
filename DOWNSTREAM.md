# DeepTailRemote downstream changes

DeepTech maintains this fork of [LewisOrton/tailremote](https://github.com/LewisOrton/tailremote).
The baseline for this audit is `ad11d54`, four commits after upstream `v2.2.0`.
See [AGENTS.md](AGENTS.md) before editing or merging upstream. Keep these changes
out of upstream contributions. Never put credentials here.

**Implemented locally** means code exists in the working tree. **Verified** refers
only to the checks listed below. **Released** requires publication. Keep retired
entries and link the replacement when an upstream change supersedes a patch.

## GitHub Actions conventions

Follow the [workflow rules in AGENTS.md](AGENTS.md#disabling-upstream-github-actions-workflows)
when changing a workflow or merging upstream changes.

| Scope | Where the workflow belongs | Example |
|---|---|---|
| Partially disabled | Keep it in `.github/workflows/`. Mark commented blocks with the DS number or gate a manual job with `workflow_dispatch`. | [DS-008](#ds-008--macos-only-releases-and-manual-windows-and-linux-builds) |
| Fully disabled | Move it to `.github/disabled-workflows/` and preserve the filename. | [DS-009](#ds-009--keep-external-pull-requests-open-for-review) |

## Audit index · 2026-12-19

All 17 items are implemented locally. No downstream release or cask has been published.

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
| 14 | Share the tag, build and artifact format between packaging, Actions and Homebrew | DS-003, DS-005 |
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

## DS-003 — Homebrew publication

**Implemented locally · Fork only · Not deployed**

[update-homebrew.yml](.github/workflows/update-homebrew.yml) runs after a stable
release is published in `DeepTechSolutionsLLC/deep-tailremote`. It verifies the
DMG digest from GitHub, app and DMG signatures, Gatekeeper assessments, team,
bundle ID, marketing version and build. It dispatches `update-cask` to
[DeepTechSolutionsLLC/homebrew-tap](https://github.com/DeepTechSolutionsLLC/homebrew-tap).
Drafts and prereleases are excluded. The tap workflow must be deployed first.

In that repository, `scripts/update_cask.rb` and `test/update_cask_test.rb`
own the template and URL, checksum, replay and downgrade checks. The first
successful dispatch generates `Casks/deep-tailremote.rb`. The cask installs
`DeepTailRemote.app` and links `Contents/MacOS/TailRemote` as `tailremote`.
Uninstall targets the DS-001 app and DS-006 daemon. Check the resulting tap
commit after dispatch. The dispatch itself does not prove installation.

**Verified.** Workflow lint passed. The tap suite passed 9 tests and 103
assertions. A local DMG fixture mounted successfully with the signed
development app inside. The workflow checked its app signature, version,
build and digest and produced the expected cask. Invalid tags, a mismatched
build and a bad digest failed. Network calls, DMG signing verification,
Gatekeeper and dispatch were simulated for this fixture.

The old upstream cask and its managed Brewfile entry were removed.
The development install uses the local installer. Before switching to Brew,
quit it and retire its user-local app and CLI link to avoid duplicate bundle
IDs and conflicting links. Live dispatch, cask installation and upgrade await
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

Set both fields in [Info.plist](macos/Packaging/Info.plist) for local packaging.
[release.yml](.github/workflows/release.yml) accepts version and positive build
separately, stamps the plist and prepares a draft. Publish separately so the
DS-003 release event fires. DS-008 disables Cloudflare publication.
[Windows packaging](windows/release.ps1) and [Windows CI](.github/workflows/build-windows.yml)
share installer names. Windows and Linux source version defaults are 2.2.0.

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
links locally. Published links depend on pushing the changes and publishing
the release. **Retire** when installation and support return to upstream or a
replacement guide covers the same fork-specific steps.

## DS-008 — macOS-only releases and manual Windows and Linux builds

**Implemented locally · 2026-12-19 · Fork only**

Keep one manually triggered [release workflow](.github/workflows/release.yml).
DeepTech currently distributes the macOS build, so a release should require
only Apple signing and notarization credentials. The inputs are version,
positive build number and optional release notes. Every dispatch now runs
the signed macOS path. The former Windows test-signing default is disabled.

The active jobs validate the DS-005 tag, build and test on macOS, then
prepare a GitHub draft and attest the artifacts. [release.sh](macos/release.sh)
supplies the macOS-only `latest.json`. The draft requires the DMG, ZIP and
manifest. It includes SHA-256 checksums and unversioned download aliases.
Publishing the draft separately triggers DS-003.

**CI policy.** Keep the other host builds available for compatibility checks
without running them on every relevant change to the macOS fork.

- [Build Windows (Unsigned)](.github/workflows/build-windows.yml) runs only
  via **Run workflow**. The push and pull request triggers are commented out.
- [CI Checks](.github/workflows/ci-checks.yml) keeps path-based macOS, web
  and shared TailRTC checks on pushes to `main`. Linux-only changes do not
  trigger CI. **Run workflow** runs the full suite including the Arch Linux
  host job. Web and TailRTC tests still use Ubuntu runners.

**CI verification.** Before this change, the [Linux host job](https://github.com/DeepTechSolutionsLLC/deep-tailremote/actions/runs/50370268471/job/155395263987)
passed. The [Windows job](https://github.com/DeepTechSolutionsLLC/deep-tailremote/actions/runs/50370268265)
passed compilation and tests, then failed packaging because the 599,040-byte
installer exceeded the 500,000-byte limit. The limit remains in place.
Actionlint passed and local trigger checks confirmed manual-only host builds.
Across 11 simulated cases, selection of macOS, web and TailRTC checks matched
the previous workflow. Manual GitHub dispatches remain untested.

**Restore or retire.** Keep the blocks marked `DS-008` commented during
upstream merges and preserve the Linux job's manual dispatch condition.
To restore automatic host checks, re-enable the Windows triggers and restore
Linux push paths, component detection and the path-based job condition from
`f5e562e`. Verify both builds before enabling them on pushes.
To resume multi-platform releases, review and restore the
inputs, metadata, signing gates, Windows/SignPath and Arch jobs, downloads,
combined manifest, aliases and provenance subjects together. Replace the
macOS-only job dependencies and checksum commands when restoring their
counterparts. Restore Cloudflare R2 and Pages only after confirming the
deployment targets and credentials. Retire this entry after verifying the
replacement release path. Keep these distribution choices out of upstream PRs.

**Verified locally.** Actionlint and all seven [release tests](tests/macos/test_release_contract.py)
passed. A local simulation checked tag validation, macOS manifest generation,
aliases, checksums, draft arguments and rejection of missing required assets.
CI signing, notarization, attestations and publication remain untested.

## DS-009 — Keep external pull requests open for review

**Implemented locally · 2026-12-19 · Fork only**

DeepTech reviews proposed changes from contributors and integrations such as
[Blacksmith](https://github.com/DeepTechSolutionsLLC/deep-tailremote/pull/1).
Keep [close-prs.yml](.github/disabled-workflows/close-prs.yml) outside
`.github/workflows/` so opening or reopening a PR does not trigger the
upstream rejection comment, closure or conversation lock. Keeping the file
as a rename lets incoming edits follow it to the inactive directory.

The [PR template](.github/PULL_REQUEST_TEMPLATE.md) asks for changes and tests.
The [issue forms](.github/ISSUE_TEMPLATE) allow links to proposed fixes.
The [README](README.md) and [translations](docs/i18n) distinguish this fork's
contribution guidance from upstream's policy.

**Verified locally.** Actionlint and YAML parsing passed. A simulated merge
of Blacksmith PR #1 at `aa61e5c` applied its runner edit to the inactive
file without a conflict. Neither tree contained an active PR closure or lock
step. Opening a new external PR on GitHub remains untested.

**Retire** if upstream removes the automation and the fork no longer needs
separate guidance. During merges, check that no active workflow restores the
close or lock steps. Keep this policy out of upstream contributions.

## DS-010 — Blacksmith runner sizes

**Extended to Linux and Windows · 2026-12-19 · Fork only**

GitHub-hosted macOS jobs repeatedly failed to acquire a runner.
[PR #1](https://github.com/DeepTechSolutionsLLC/deep-tailremote/pull/1)
moved macOS jobs to Blacksmith.
[PR #2](https://github.com/DeepTechSolutionsLLC/deep-tailremote/pull/2)
added 4-vCPU Linux and Windows runners and Blacksmith checkout on Linux.
Use the smallest [Blacksmith runners](https://docs.blacksmith.sh/blacksmith-runners/overview)
for each existing OS and architecture to conserve the organization's
shared monthly allowance.

| Workflow | Job | Blacksmith runner |
|---|---|---|
| [CI Checks](.github/workflows/ci-checks.yml) | `changes`, `web-checks`, `tailrtc-tests`, `build-linux` | `blacksmith-2vcpu-ubuntu-2604` |
| [CI Checks](.github/workflows/ci-checks.yml) | `macos-tests` | `blacksmith-6vcpu-macos-15` |
| [Build Windows](.github/workflows/build-windows.yml) | `build-windows` | `blacksmith-2vcpu-windows-2025` |
| [Release](.github/workflows/release.yml) | `meta`, `publish` | `blacksmith-2vcpu-ubuntu-2604` |
| [Release](.github/workflows/release.yml) | `build-macos` | `blacksmith-6vcpu-macos-26` |
| [Homebrew](.github/workflows/update-homebrew.yml) | `notify-tap` | `blacksmith-6vcpu-macos-15` |

GitHub Actions still schedules the jobs. Keep the Blacksmith GitHub App
authorized for this repository. The release and tap jobs use their existing
GitHub secrets on Blacksmith when triggered. Preserve DS-008 triggers and
the existing checkout actions. Keep [Actionlint](.github/actionlint.yaml)
in sync with all four labels. The inactive [PR workflow](.github/disabled-workflows/close-prs.yml)
also uses the 2-vCPU Linux label and stays disabled under DS-009.

**Initial verification.** Actionlint passed.
In [CI run #3](https://github.com/DeepTechSolutionsLLC/deep-tailremote/actions/runs/50380943507)
on `63dec98`, the [6-vCPU Blacksmith Mac](https://github.com/DeepTechSolutionsLLC/deep-tailremote/actions/runs/50380943507/job/155433310241)
passed all 157 host tests and seven release contract tests. Web and TailRTC
passed. The Linux host job was skipped as intended. The macOS 26 release
build, signing, notarization and Homebrew dispatch remain untested.

**Runner sizing.** Actionlint passed. Comparing the parsed workflows with
`1af21ff` confirmed only Linux and Windows runner sizes changed. The
manual Linux and Windows builds on 2 vCPUs remain untested.

**Retire** when the fork moves off Blacksmith. Update the runner labels,
checkout actions and lint configuration together, then verify runner
assignment and tests on each platform.
