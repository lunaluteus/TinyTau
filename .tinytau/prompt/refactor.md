---
name: Worker Mode `Refactor`
description: Resolve technical debt, doc-code drift, or follow-ups from Sync/Bump before taking on new Feat work.
---

## Procedure

1. Refactor or repair the Lean code in `<ProjectName>/`, updating any `@[blueprint "..."]` attributes and companion `*AI.lean` modules as needed.
2. Update all affected callers and docstrings across the repository.
3. Verify per [`guide/check.md`](/.tinytau/guide/check.md) (`lake build --wfail`, and `lake exe vbp build && lake exe vbp check` if blueprint nodes changed).
4. Review your changes against [`guide/rubrics.md`](/.tinytau/guide/rubrics.md) and commit per [`worker.md`](./worker.md#committing-work).
