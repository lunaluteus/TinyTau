---
name: Worker Mode `Feat`
description: Formalize an open Blueprint/ target in Lean 4 and attach it via blueprint_attach.
---

## Procedure

1. **Inspect Context & Upstream First**: Inspect the target block in `Blueprint/` and its already-formalized prerequisites via `lake exe vbp query frontier <label>`, `lake exe vbp query node-compact <label>`, and the relevant `<ProjectName>/` Lean modules. Search Mathlib, Tau Ceti, and the local repository for reusable lemmas and structures—but **preserve statement fidelity**: reuse the blueprint's already-formalized prerequisite definitions in the theorem statement rather than silently swapping them for different upstream definitions (use upstream lemmas freely inside proofs and helpers).
2. **Write Lean & Companion Notes Together**:
   - Write clean Lean 4 definitions and proofs in `<ProjectName>/` (never custom `axiom`s or `native_decide`), attaching declarations per [`schema/docs.md`](/.tinytau/schema/docs.md#connecting-declarations-to-the-blueprint).
   - **Disciplined `sorry` boundary**: Leaving `sorry` is allowed *only* when intentionally scaffolding statement-first definitions/theorems for a chapter (so statements can be reviewed and interfaces verified early) or factoring out explicit sub-lemmas as separate blueprint targets. When proving a specific target node, complete its proof without leaving `sorry` behind.
   - Add missing informal proofs and stepping-stone lemmas in `*AI.lean` modules per [`schema/docs.md`](/.tinytau/schema/docs.md#authoring-ailean-modules). If no upstream PR is opened for a substantive manuscript error, document the correction under `# Errata`.
3. **Verify & Commit**: Follow [`worker.md`](../worker.md#committing-work).
