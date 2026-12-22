# Working on DeepTailRemote

Read [DOWNSTREAM.md](DOWNSTREAM.md) before editing or syncing with upstream.
This fork tracks LewisOrton/tailremote. Prefer upstream behavior wherever possible.
Reuse existing scripts and keep fork-specific automation separate. Keep changes suitable for upstream
review separate from DeepTech packaging, identity, and distribution changes.

- Use **DeepTailRemote** for all product branding, including `DeepTailRemote.app`,
  installer volumes, release assets, the CLI's messages, native UI and viewer.
  Preserve upstream attribution, the internal `TailRemote` executable and Swift
  target, the `tailremote` command and the `deep-tailremote` cask token.
- Keep release tags, plist versions, latest.json and the tap in sync (DS-003,
  DS-005). Use only DeepTech credentials (DS-002) and fork update sources.
  Keep the daemon, socket and settings separate from upstream (DS-006).
- Update the registry in the same change as each intentional deviation.
  Use a stable DS number and record the rationale, scope, affected files,
  verification, upstream disposition, and removal conditions.
- Distinguish decisions from shipped behavior. Record implementation and
  test evidence only after the work is done. Keep untested cases explicit.
- When integrating upstream, review active entries against the incoming
  changes. Preserve implemented deviations and rerun the relevant checks.
  If upstream supersedes a patch, link the upstream change and retire the
  entry once the local patch is removed and the result verified.
- Keep fork-specific files and changes out of upstream contributions.
  Never record signing secrets or credentials in the registry.

## macOS interface

Use [layout B](docs/main-page-wireframes.html) for the Mac home screen and
the [Settings design](docs/mac-redesign-wireframe.html) for preferences.
Follow the placement and testing guidance in the [UX log](docs/VIEWER-PROPOSALS.md).
Track proposals and local review there. Move accepted UX changes into the
downstream registry after user testing and approval.

## Local development and distribution

- Use `mise run test` for local checks. `mise run dev` builds and launches
  the debug app from `macos/.build` without testing or installing it.
  See [development instructions](docs/DEVELOPMENT.md).
- Keep release operations explicit. `mise run release` signs and notarizes
  locally and uploads a GitHub draft. `mise run publish` makes it public
  and updates the Homebrew tap. Neither is a test command. Follow DS-011.
- Leave `.github/workflows/` absent. Archive upstream workflows under
  `.github/disabled-workflows/` with their original filenames and contents
  (DS-008). Keep the fork-only Homebrew workflow inactive too (DS-003).
- After an upstream merge, compare the archive to the incoming upstream
  workflow tree. Carry over changes, new files and removals, and check that
  no workflow became active. Keep fork settings out of the archived YAML.
