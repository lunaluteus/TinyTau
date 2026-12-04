# Blueprint source rules

The publisher owns source prose, document order, assets and statement labels. The downstream repository has these Blueprint inputs:

| Path | Owner and role |
| --- | --- |
| `TinyTauBlueprint/Chapters/*.lean except the AI companion files` | Synchronized human chapters. Update through Sync. |
| `TinyTauBlueprint/Chapters/*-ai.lean` | Editable prose, proofs and checked Lean declarations. `Notes-ai.lean` accompanies `Notes.lean`. |
| `TinyTauBlueprint/Chapters/_Bundle.lean` | Synchronized imports and includes in publisher order. |
| `TinyTauBlueprint/Chapters/static/` | Synchronized assets served at their original paths relative to the site root. |

Use the original statement label in `@[blueprint "label"]` and `:::proof "label"`. Add prerequisites or explanatory text in the companion. Give new Blueprint entries durable labels. Section and Blueprint reference roles provide navigation. Add a `uses` edge only when describing an informal dependency that the project-level automatic analysis cannot infer.

Keep Lean statements faithful to the human statements, including hypotheses and degenerate cases. Document non-obvious definitions and cite source claims with stable labels and a source revision where useful. Follow the [formalization rubrics](../guide/rubrics.md).
