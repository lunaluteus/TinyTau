---
name: TinyTau Blueprint Navigation
description: Navigate Blueprint/ and formalization status using progressive disclosure via `lake exe vbp query`.
---

Avoid reading entire `Blueprint/` trees or generated HTML. Use `lake exe vbp query` (all commands output structured JSON from `_out/site`; run `lake exe vbp build` first when sources changed) to drill down from overview to the exact target:

1. **Overview & Backlog (Coarse)**:
   - `lake exe vbp query stats` — overall formalization counts and progress.
   - `lake exe vbp query prose-backlog` — unformalized nodes with `readyForFormalization`, `openPrerequisites`, and `blockingDownstream` (best starting point for picking the next `Feat` target).
   - `lake exe vbp query work-queue` — prioritized actionable queue across the blueprint.
   - `lake exe vbp check` — validate blueprint integrity (missing targets, cycles, errors).
   - `lake exe vbp query labels` / `owners` / `tags` — lightweight indexes when you only need names or grouping.

2. **Target Scoping & Frontier (Neighborhood)**:
   - `lake exe vbp query frontier <label>` — traverse `<label>`'s dependency closure, partition prerequisites into actionable/blocked/complete/unresolved, and emit bounded `nextActions`.
   - `lake exe vbp query uses <label>` / `used-by <label>` — inspect only direct prerequisites or downstream dependents.
   - `lake exe vbp query status <label>` — check one node's formalization verdict (`complete`, `sorry`, etc.).
   - `lake exe vbp query search <text>` / `code <decl>` — find nodes by keyword or reverse-lookup from a Lean declaration name.

3. **Node Details (Compact First)**:
   - `lake exe vbp query node-compact <label>` — authored metadata, source locations, uses, declarations, and status *without* heavy rendered HTML payloads (prefer this over `node <label>`).
   - `lake exe vbp query node <label>` — full node payload only when rendered HTML or full metadata is explicitly needed.

4. **Read Only Relevant Sources**:
   - In `Blueprint/`, distinguish human-generated modules (read-only) from AI companion modules (`*AI.lean`, which hold `blueprint_attach` bindings and supplementary exposition). Open only the relevant `:::theorem` / `:::lemma_` / `:::definition` / `:::proof` blocks for your target and its direct dependencies.
   - In `<ProjectName>/`, open only the Lean files defining or proving those direct dependencies.
