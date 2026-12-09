---
name: Resolve
description: Drain concrete TODO: leftovers written by Sync or Bump before starting new Feat work.
---

## Procedure

1. **Pick One Leftover**: Choose one coherent `TODO:` comment (or a tightly coupled cluster for the same declaration or label) found in `Blueprint/` or `<ProjectName>/`:
   - **Modified human statement (`Sync`)**: Update the Lean statement and proof in `<ProjectName>/` to match `Blueprint/`, and re-enable `blueprint_attach` in `*AI.lean`. If substantial new proof work is needed, realign the statement and attachment with a disciplined `sorry` (per [`feat.md`](./feat.md)) so `Feat` completes it next.
   - **Deleted or renamed human label (`Sync`)**: Prune or update obsolete declarations in `<ProjectName>/` and their callers.
   - **Upstream-absorbed code or temporary glue (`Bump`)**: Replace redundant local declarations with the new Mathlib/Tau Ceti API, drop temporary glue shims, and update callers and `blueprint_attach` bindings.
2. **Clear the Marker**: Delete the resolved `TODO:` comment block in the same commit so `Resolve` does not re-trigger on it. (If genuinely blocked by an upstream or human-side ambiguity, replace the `TODO:` with a brief blocker note for the supervisor/human.)
3. **Verify & Commit**: Follow [`worker.md`](../worker.md#committing-work).
