---
name: Supervisor Review and Refactor Guidance
description: How the supervisor audits worker commits against TinyTau rubrics and issues focused refactor directives.
---

## Procedure

1. **Inspect Recent Activity**:
   - Whenever new commits have landed since the last review, inspect their diffs (`git log -n 10 --stat` and `git show <sha>`), `lake exe vbp query stats`, and CI status if available. Do not stop at checking progress or CI logs without reading the diff.

2. **Audit Against [`guide/rubrics.md`](/.tinytau/guide/rubrics.md)**:
   - Evaluate the diffs against every applicable rubric in [`guide/rubrics.md`](/.tinytau/guide/rubrics.md) (correctness, blueprint integrity, reuse, scope, API design, placement, naming, documentation, and proof quality), and verify that any `Sync`/`Bump` `TODO:` leftovers are being cleanly drained.
   - **Early Statement Review**: When new declarations land with `sorry` proofs (per [`worker/feat.md`](../worker/feat.md)), audit them against the rubrics *before* heavy proof work begins.

3. **Dispatch Concrete Feedback**:
   - If everything is solid, let the worker continue `Feat` uninterrupted.
   - If cleanup is warranted, send the worker **one** cohesive, prioritized refactor directive naming the exact files/declarations and desired outcome (e.g. which duplicate to remove, which statement to realign, which general infrastructure to extract into `<ProjectName>/ForTauCeti/`, or how to split/reorganize a module).
   - If a commit introduced a correctness or rubric violation (e.g. mis-formalized statement, undisciplined `sorry`, or broken blueprint fidelity), prioritize fixing that before further `Feat` work.
