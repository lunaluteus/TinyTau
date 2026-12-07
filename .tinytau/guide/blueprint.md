---
name: TinyTau Blueprint Navigation
description: Crash course on the VersoBlueprint formalization state machine and progressive navigation via `lake exe vbp query`.
---

## VersoBlueprint State Machine (Crash Course)

`lake exe vbp build` compiles `Blueprint/` and `<ProjectName>/` into `_out/site/`, producing both the HTML blueprint site and a structured index. Each blueprint node moves through four states tracked in that index:

| State | Meaning | Typical `vbp query` signal |
| --- | --- | --- |
| **Prose-only** | Statement exists in `Blueprint/`, no Lean declaration attached via `blueprint_attach` yet. | Listed in `prose-backlog` (`readyForFormalization: true` once prerequisites are done); `frontier` emits `formalize-prose`. |
| **Statement formalized (`sorry`)** | Lean declaration exists in `<ProjectName>/` and is attached via `blueprint_attach`, but its proof/body still uses `sorry`. | Listed in `work-queue`; `frontier` emits `complete-native-proof` (or `complete-native-implementation`). |
| **Locally complete** | This node's own Lean declaration is sorry-free, but at least one upstream dependency is still unformalized or uses `sorry`. | `nativeLocallyComplete: true`, `state != "complete"`; `frontier` points to the blocking prerequisite (`resolve-dependency-sorry`). |
| **Complete** | This node and all of its transitive dependencies are formalized without `sorry` or non-standard axioms. | `state: "complete"`, `requiredComplete: true`. |

For full details on the realization model, graph semantics, and CLI schema, see the upstream VersoBlueprint documentation:
- [VersoBlueprint Manual](https://github.com/leanprover/verso-blueprint/blob/v4.37.0/doc/MANUAL.md)
- [VersoBlueprint CLI & Query API](https://github.com/leanprover/verso-blueprint/blob/v4.37.0/doc/API.md)
- [Realization Model](https://github.com/leanprover/verso-blueprint/blob/v4.37.0/doc/design/REALIZATION_MODEL.md)

## Progressive Navigation (`lake exe vbp query`)

`lake exe vbp query` reads the `_out/site/` index directly (instant JSON, no Lean recompilation; run `lake exe vbp build` first when sources changed). Drill down from coarse to fine instead of reading entire `Blueprint/` trees:

1. **Overview & Next Target**:
   - `lake exe vbp query stats` — single-call site census (global counts by state/kind, plus `actionableCount`, `proseOnlyCount`, `readyProseCount`, and `unresolvedReferenceCount` on `VersoBlueprint ≥ 8ea1184`).
   - `lake exe vbp query work-queue` — prioritized actionable queue (same ranking as the summary page's *Actionable priorities*) across ready prose-only and `sorry` nodes.
   - `lake exe vbp query prose-backlog` — prose-only nodes awaiting Lean statements (check `readyForFormalization` and `blockingDownstream`).

2. **Dependency Frontier**:
   - `lake exe vbp query frontier <label>` — traverses `<label>`'s prerequisite closure, partitions dependencies into actionable / blocked / complete / unresolved, and lists concrete `nextActions`.

3. **Compact Node Details**:
   - `lake exe vbp query node-compact <label>` — source locations, attached Lean declarations, uses, and status *without* heavy rendered HTML payloads (prefer this over `node <label>`).

4. **Open Only Relevant Sources**:
   - In `Blueprint/`, distinguish human-generated files (read-only) from `*AI.lean` companion files (which hold `blueprint_attach` bindings and supplementary exposition). Open only the blocks for your target and its direct dependencies.
   - In `<ProjectName>/`, open only the Lean modules defining or proving those direct dependencies.

Single-point helpers when needed: `uses <label>`, `used-by <label>`, `status <label>`, `search <text>`, `code <decl>`, `labels`, and `lake exe vbp check`.
