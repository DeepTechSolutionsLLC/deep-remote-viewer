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
