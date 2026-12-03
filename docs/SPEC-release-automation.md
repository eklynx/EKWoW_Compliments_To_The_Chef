# Spec: Release automation

Source of truth for `scripts/set-interface.sh`, `scripts/bump-version.sh`, `.github/workflows/release.yml`, `.github/workflows/update-interface.yml`. Tests: `tests/test-scripts.sh` (script requirements). Workflow requirements are verified manually (see bottom).

## Interface update (`set-interface.sh`, `update-interface.yml`)
- **REQ-IF-1** Rewrites the `## Interface:` line to the given number; prints it; exit 0.
- **REQ-IF-2** No other TOC line changes.
- **REQ-IF-3** Same value as current: exit 0, file unchanged.
- **REQ-IF-4** Argument must match `^[0-9]{5,6}$`; otherwise exit 1, file unchanged.
- **REQ-IF-5** Missing TOC or missing `## Interface:` line: exit 1.
- **REQ-IF-6** (workflow) `update-interface.yml` is `workflow_dispatch` with input `interface_version`; commits only the `.toc` to `main` if it changed; then dispatches `release.yml` passing `bump` (default patch) and `prerelease` (default false). Its only edit is the Interface line.

## Version bump (`bump-version.sh`)
- **REQ-VER-1** `patch` increments Z. **REQ-VER-2** `minor` increments Y, Z=0. **REQ-VER-3** `major` increments X, Y=Z=0.
- **REQ-VER-4** Only the `## Version:` line changes; the new version is the only stdout.
- **REQ-VER-5** Bump type outside patch|minor|major, or no argument: exit 1, file unchanged.
- **REQ-VER-6** Current version not strictly `X.Y.Z`, or no `## Version:` line: exit 1, file unchanged.
- **REQ-VER-7** Works on the real repo TOC.

## Release (`release.yml`)
- **REQ-REL-1** `workflow_dispatch` inputs: `bump` (choice, default patch), `prerelease` (boolean, default false).
- **REQ-REL-2** Fails before any push if a tag equal to the new version already exists.
- **REQ-REL-3** Commits the bumped `.toc` to `main` as `github-actions[bot]`; the zip is never committed.
- **REQ-REL-4** Runs `package.sh` unchanged; attaches `EKWoW_Compliments_To_The_Chef.zip`.
- **REQ-REL-5** Creates the release/tag named exactly the version (no `v` prefix) at the bump commit, with generated notes; `--prerelease` iff `prerelease` is true.

## Manual verification (workflows)
1. `gh workflow run release.yml -f bump=patch -f prerelease=true` → pre-release `1.0.6` with zip; `main` has "Release 1.0.6".
2. `gh workflow run update-interface.yml -f interface_version=120105` → no commit (unchanged), release dispatched.
3. Run with a re-used tag → fails before pushing (REQ-REL-2).
