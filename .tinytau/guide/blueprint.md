---
name: TinyTau Blueprint Navigation
description: Inspect Blueprint/ and formalization status using progressive disclosure and lake exe vbp query.
---

1. **Map `Blueprint/`**: List files under `Blueprint/` to distinguish human-generated modules (read-only) from AI companion modules (`*AI.lean`).
2. **Query Blueprint Status**: Run `lake exe vbp build` (when sources changed) and inspect open targets and dependencies with `lake exe vbp query labels`, `lake exe vbp query node <label>`, and `lake exe vbp query status <label>`.
3. **Read Target Exposition**: Open only the relevant `:::theorem` / `:::lemma_` / `:::definition` / `:::proof` blocks and surrounding prose in `Blueprint/` for your target and its direct dependencies.
4. **Inspect Lean Sources**: Open only the Lean files under `<ProjectName>/` that define or prove those dependencies.
