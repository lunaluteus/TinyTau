---
name: Worker Mode `Refactor`
description: Resolve concrete technical debt, doc-code drift, or follow-ups from Sync/Bump.
---

## Procedure

1. Pick one cohesive cleanup—such as a follow-up left by a recent `Sync` or `Bump` commit, a local declaration now absorbed into Mathlib or Tau Ceti, generalizing and extracting reusable infrastructure into `<ProjectName>/ForTauCeti/`, unused/duplicate helpers, or doc–code drift.
2. Refactor or repair the Lean code in `<ProjectName>/`, updating Blueprint attachments (per [`schema/docs.md`](/.tinytau/schema/docs.md#connecting-declarations-to-the-blueprint)) and companion `*AI.lean` modules as needed.
3. Update all affected callers and docstrings across the repository.
4. Verify and commit per [`worker.md`](../worker.md#committing-work).
