---
name: Supervisor Review and Refactor Guidance
description: How the supervisor audits worker commits against TinyTau rubrics and issues focused Refactor directives.
---

## Procedure

1. **Inspect Recent Activity**:
   - Review recent worker commits (`git log -n 10 --stat` and targeted `git show <sha>`), `lake exe vbp query stats`, and CI status if available.
   - Focus on substance rather than style nitpicks.

2. **Check Against [`guide/rubrics.md`](/.tinytau/guide/rubrics.md)**:
   - **Correctness & Blueprint Faithfulness (`correctness`, `blueprint`)**: Do attached Lean statements faithfully match the human prose and reuse existing blueprint definitions without hidden strengthening/weakening or vacuous hypotheses?
   - **Reuse & Duplication (`reuse`, `generality`)**: Are there duplicate helpers, local declarations already available in Mathlib/Tau Ceti, or `Sync`/`Bump` follow-ups waiting to be cleaned up?
   - **Structure & API (`placement`, `api-design`, `proof-quality`)**: Are files, imports, namespaces, and public APIs organized cleanly and kept readable (no sprawling mega-files, no misplaced declarations, no fragile proof sprawl)?

3. **Dispatch Concrete Feedback**:
   - If everything is solid, let the worker continue `Feat` uninterrupted.
   - If cleanup is warranted, send the worker **one** cohesive, prioritized [`Refactor`](../worker/refactor.md) directive naming the exact files/declarations and desired outcome (e.g. which duplicate to remove, which statement to realign, or how to split/reorganize a module).
   - If a commit introduced a correctness or rubric violation (e.g. mis-formalized statement, undisciplined `sorry`, or broken blueprint fidelity), prioritize fixing that before further `Feat` work.
