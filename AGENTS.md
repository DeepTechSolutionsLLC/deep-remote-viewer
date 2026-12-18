# Working on DeepTailRemote

Read [DOWNSTREAM.md](DOWNSTREAM.md) before editing or syncing with upstream.
This fork tracks LewisOrton/tailremote. Keep changes suitable for upstream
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

## Disabling upstream GitHub Actions workflows

- **Partially disabled (DS-008).** Keep the file in `.github/workflows/`.
  Comment out unused triggers, jobs or steps and mark them with the DS number.
  For a manual-only job in a shared workflow, use a `workflow_dispatch`
  condition so other jobs can still run automatically.
- **Fully disabled (DS-009).** Move the entire file to
  `.github/disabled-workflows/` with its original filename. Avoid leaving
  an empty or fully commented file in `.github/workflows/`.
- Record either change in [DOWNSTREAM.md](DOWNSTREAM.md). After upstream
  merges, verify that disabled workflows stay outside the active directory
  and that active workflows retain the intended triggers and job conditions.
