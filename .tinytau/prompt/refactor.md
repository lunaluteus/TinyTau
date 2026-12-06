---
name: Worker Mode `Refactor`
description: Resolve technical debt, doc-code drift, or follow-ups from Sync/Bump before taking on new Feat work.
---

## Procedure

1. Refactor or repair the Lean code in `<ProjectName>/`, updating Blueprint attachments (per [`schema/docs.md`](/.tinytau/schema/docs.md#connecting-declarations-to-the-blueprint)) and companion `*AI.lean` modules as needed.
2. Update all affected callers and docstrings across the repository.
3. Verify and commit per [`worker.md`](./worker.md#committing-work).
