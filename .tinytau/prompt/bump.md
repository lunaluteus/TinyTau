---
name: Bump
description: Upgrade the upstream TauCeti dependency when a new stable Lean release tag is available and keep the build green.
---

## Goal

Adopt the new stable `TauCeti` release (`<latest-upstream-tag>`) rapidly and cleanly. Prioritize passing [`guide/check.md`](/.tinytau/guide/check.md) first; defer larger cleanups or deduplications of newly redundant local code to follow-up `Refactor` commits.

## Procedure

1. **Inspect Upstream Release Pin**:

   ```sh
   git fetch --depth 1 https://github.com/TauCetiProject/TauCeti.git tag <latest-upstream-tag>
   git show <latest-upstream-tag>:lean-toolchain
   ```

2. **Update Pins & Manifest**:
   - Update `TauCeti`'s `rev` in `lakefile.toml` and update `lean-toolchain` to match.
   - Update `VersoBlueprint` / `PandocVerso` pins if required by the new Lean toolchain.
   - Run `lake update TauCeti` (or `lake update` if Blueprint packages also bumped).

3. **Adapt & Verify Build First**:
   - Run `lake build --wfail` and fix minimal breaking changes in `<ProjectName>/` and `Blueprint/` (`*AI.lean` / `Blueprint.lean`).
   - Record any newly redundant local code in the commit message (or a brief note in the relevant `*AI.lean`) for a follow-up `Refactor` commit.

4. **Self-Check & Commit**:
   - Verify `python3 .tinytau/scripts/sync.py check` and `lake build --wfail` pass cleanly.
   - Review against [`guide/rubrics.md`](/.tinytau/guide/rubrics.md) and commit per [`worker.md`](./worker.md#committing-work).
