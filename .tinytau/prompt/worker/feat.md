---
name: Worker Mode `Feat`
description: Formalize an open Blueprint/ target in Lean 4 and attach it via blueprint_attach.
---

## Procedure

1. **Inspect Context & Upstream First**: Inspect the target block in `Blueprint/` and its already-formalized prerequisites via `lake exe vbp query frontier <label>`, `lake exe vbp query node-compact <label>`, and the relevant `<ProjectName>/` Lean modules. Search Mathlib, Tau Ceti, and the local repository for reusable lemmas and structures—but **preserve statement fidelity**: reuse the blueprint's already-formalized prerequisite definitions in the theorem statement rather than silently swapping them for different upstream definitions (use upstream lemmas freely inside proofs and helpers).
2. **Write Lean & Companion Notes Together**:
   - **Statements Before Proofs**: For a new topic, formalize `Defs.lean`/`Basic.lean` and `blueprint_attach` the main theorem statements before tackling hard proofs, so statement fidelity and the blueprint dependency graph can be verified early; then discharge `sorry` targets one coherent unit at a time (within the permitted `sorry` scope in [`guide/rubrics.md`](/.tinytau/guide/rubrics.md#correctness-and-faithfulness-correctness)).
   - Write clean Lean 4 definitions and proofs in `<ProjectName>/` (never custom `axiom`s or `native_decide`), attaching declarations per [`schema/docs.md`](/.tinytau/schema/docs.md#connecting-declarations-to-the-blueprint).
   - Add missing informal proofs and stepping-stone lemmas in `*AI.lean` modules per [`schema/docs.md`](/.tinytau/schema/docs.md#authoring-ailean-modules). If no upstream PR is opened for a substantive manuscript error, document the correction under `# Errata`.
3. **Verify & Commit**: Follow [`worker.md`](../worker.md#committing-work).
