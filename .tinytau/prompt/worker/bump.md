---
name: Bump
description: Upgrade upstream TauCeti, VersoBlueprint, and PandocVerso dependencies when a newer compatible release (stable or RC) is available and keep the build green.
---

## Goal

Adopt a newer compatible `TauCeti` release (`<latest-upstream-tag>`, stable or `-rc<n>`)—or newer compatible `VersoBlueprint` / `PandocVerso` revisions on the current toolchain—rapidly and cleanly. Prioritize passing [`guide/check.md`](/.tinytau/guide/check.md) first; defer larger cleanups or deduplications of newly redundant local code to follow-up `Refactor` commits.

## Procedure

1. **Inspect Upstream Release Pins**:

   ```sh
   git fetch --depth 1 https://github.com/TauCetiProject/TauCeti.git tag <latest-upstream-tag>
   git show <latest-upstream-tag>:lean-toolchain
   ```

   Verify that `VersoBlueprint` and `PandocVerso` have compatible revisions for that `lean-toolchain` before bumping the toolchain.

2. **Update Pins & Manifest**:
   - Update `TauCeti`'s `rev` in `lakefile.toml` and update `lean-toolchain` to match.
   - Update `VersoBlueprint` and `PandocVerso` pins in `lakefile.toml` to their compatible revisions for the target toolchain.
   - Run `lake update` (or `lake update TauCeti` if only `TauCeti` changed).

3. **Adapt & Verify Build First**:
   - Run `lake build` and fix minimal breaking changes in `<ProjectName>/` and `Blueprint/` (`*AI.lean` / `Blueprint.lean`).
   - Record any newly redundant local code in the commit message (or a brief note in the relevant `*AI.lean`) for a follow-up `Refactor` commit.

4. **Verify & Commit**: Follow [`worker.md`](../worker.md#committing-work).
