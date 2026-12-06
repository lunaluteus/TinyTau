---
name: Worker Mode `Feat`
description: Formalize an open Blueprint/ target in Lean 4 and attach it via blueprint_attach.
---

## Procedure

1. **Search Upstream First**: Search Mathlib, Tau Ceti, and the local repository for existing definitions, structures, and lemmas you can reuse.
2. **Read Context**: Inspect the target block in `Blueprint/` and its dependencies via `lake exe vbp query node <label>` and the relevant `<ProjectName>/` Lean modules.
3. **Write Lean & Companion Notes Together**:
   - Write complete, clean Lean 4 definitions and proofs in `<ProjectName>/` (no `sorry` or custom `axiom`s), attaching declarations per [`schema/docs.md`](/.tinytau/schema/docs.md#connecting-declarations-to-the-blueprint).
   - If the human exposition needs intermediate stepping-stone lemmas or a missing informal proof, add them in `Blueprint/<Topic>AI.lean` (and include it in `Blueprint.lean`).
4. **Verify & Commit**: Follow [`worker.md`](./worker.md#committing-work).
