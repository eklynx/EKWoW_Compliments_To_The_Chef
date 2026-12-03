# Implementation notes: release automation

## Decisions not in the spec
- Logic lives in `scripts/*.sh` (testable with `tests/test-scripts.sh`); workflows only call them.
- Scripts take an optional `TOC_FILE` env var so tests run on temp copies. Without it they require exactly one `*.toc` in the cwd.
- TOC edits use `awk` + `cat > file` rather than `sed -i` (macOS/Linux differ) and keep file mode.
- Release checks out into a folder named `EKWoW_Compliments_To_The_Chef` because `package.sh` does `cd ..` and zips by folder name. `package.sh` itself is unchanged.
- Workflow inputs go through `env:` rather than being interpolated into `run:` (avoids script injection).
- The release tag points at the bump commit (`--target <sha>`), so tag and TOC always agree.
- `concurrency: release` serializes releases so two dispatches can't race on the same version.

## Things that changed / differ from what you might expect
- **Chaining:** you chose for `update-interface.yml` to auto-dispatch the release, so it also takes `bump` and `prerelease` inputs and passes them through. It still edits only the Interface line itself. If the Interface is unchanged it skips the commit but still dispatches.
- **Version gap:** TOC is 1.0.5 but the latest tag is 1.0.4. The first patch release will be 1.0.6; 1.0.5 is never tagged.
- `.gitignore` already ignores the zip, so it is never committed.

## Tradeoffs / things to know
- Pushing to `main` needs the bot allowed past any branch protection.
- `GITHUB_TOKEN` pushes don't trigger other workflows; the dispatch uses `gh workflow run` (allowed, needs `actions: write`).
- Release notes are auto-generated (`--generate-notes`); tags on a partial failure: if `gh release create` fails after the bump push, `main` has the bump but no tag. Re-running would bump again (1.0.7). Delete/fix manually if that happens.
- Not done: Wago/CurseForge upload (`X-Wago-ID` exists in the TOC but is out of scope).
- I did not run anything against GitHub. Nothing is committed yet. Verified locally: 29 script tests pass, both workflow YAMLs parse (no actionlint installed), and `package.sh` zips as expected.
