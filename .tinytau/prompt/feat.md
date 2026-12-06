---
name: Worker Mode `Feat`
description: Formalize an open Blueprint/ target in Lean 4 and attach it via @[blueprint].
---

## Procedure

1. **Search Upstream First**: Search Mathlib, Tau Ceti, and the local repository for existing definitions, structures, and lemmas you can reuse.
2. **Read Context**: Inspect the target block in `Blueprint/` and its dependencies via `lake exe vbp query node <label>` and the relevant `<ProjectName>/` Lean modules.
3. **Write Lean & Companion Notes Together**:
   - Write complete, clean Lean 4 definitions and proofs in `<ProjectName>/` (no `sorry` or custom `axiom`s), attaching declarations to the target with `@[blueprint "<label>", nolint docBlame]` without a `/-- ... -/` docstring (see [`schema/docs.md`](/.tinytau/schema/docs.md)).
   - If the human exposition needs intermediate stepping-stone lemmas or a missing informal proof, add them in `Blueprint/<Topic>AI.lean` (and include it in `Blueprint.lean`).
4. **Verify**: Run `lake build --wfail`, `lake exe vbp build`, and `lake exe vbp check` per [`guide/check.md`](/.tinytau/guide/check.md).
5. **Self-Check & Commit**: Review your changes against [`guide/rubrics.md`](/.tinytau/guide/rubrics.md) and commit per [`worker.md`](./worker.md#committing-work).
