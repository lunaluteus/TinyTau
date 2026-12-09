---
name: Resolve
description: Drain concrete -- TODO: leftovers written by Sync or Bump before starting new Feat work.
---

## Procedure

1. **Locate Leftovers**: Search `Blueprint/` (`*AI.lean`) and `<ProjectName>/` for `-- TODO:` markers (e.g. `rg -- '-- TODO:' Blueprint/ <ProjectName>/`). Pick one coherent leftover (or a tightly coupled cluster for the same declaration or label).
2. **Resolve the Leftover**:
   - **Modified human statement (`Sync`)**: Update the Lean statement and proof in `<ProjectName>/` to match the updated `Blueprint/` statement, and re-enable `blueprint_attach` in `*AI.lean`. If the revised statement requires substantial new proof work, realign the statement and attachment with a disciplined `sorry` (per [`feat.md`](./feat.md)) so `Feat` completes the proof next.
   - **Deleted or renamed human label (`Sync`)**: Prune or update obsolete declarations in `<ProjectName>/` and their callers.
   - **Upstream-absorbed code or temporary glue (`Bump`)**: Replace redundant local declarations with the new Mathlib or Tau Ceti API, drop temporary compatibility shims, and update callers and `blueprint_attach` bindings.
3. **Clear the Marker**: Remove the resolved `-- TODO:` comment in the same commit so `Resolve` does not re-trigger on it. (If a leftover is genuinely blocked by an upstream or human-side ambiguity, replace the `-- TODO:` with a brief blocker note for the supervisor/human instead of leaving a looping `-- TODO:`.)
4. **Verify & Commit**: Follow [`worker.md`](../worker.md#committing-work).
