---
name: Documentation and Blueprint Organization Schema
description: Contract and annotated examples for organizing Library/, Blueprint/, *AI.lean bindings, and Blueprint.lean.
---

## Layout and Ownership

- **Human-generated files (strictly read-only for AI)**: every file under `Blueprint/` except `.lean` files whose stem ends with `AI` (synced mechanically per [`schema/pandoc.md`](/.tinytau/schema/pandoc.md)).
- **AI-maintained blueprint files**: any `.lean` modules under `Blueprint/` whose stem ends with `AI` (at any depth), plus the root `Blueprint.lean`. Organize them freely as needed—there is no required directory mirror or fixed naming hierarchy beyond the `*AI.lean` suffix.
- **AI-maintained Lean library**: `<ProjectName>/` and `<ProjectName>.lean`, separating general upstreamable infrastructure under `<ProjectName>/ForTauCeti/` from paper-specific modules outside it (see [`guide/rubrics.md`](/.tinytau/guide/rubrics.md)).

Illustrative minimal layout:

```text
<ProjectName>/
  ForTauCeti/           # Upstreamable infrastructure
    ...
  Arithmetic.lean       # Pure Lean 4 `module` (no VersoBlueprint / Blueprint imports)
Blueprint/
  Arithmetic.lean       # Synced from upstream AST (read-only for AI)
  ArithmeticAI.lean     # `blueprint_attach` bindings + optional supplementary Verso notes
Blueprint.lean          # Root VersoBlueprint index
```

## Lean Library Documentation

- Keep `<ProjectName>/` pure, **self-contained** Lean 4: use `module`, write normal `/-- ... -/` docstrings, **never** import `VersoBlueprint`, `PandocVerso`, or `Blueprint.*`, and **do not back-reference the manuscript or Blueprint labels/section numbers** in Lean docstrings (alignment belongs in `Blueprint/*AI.lean`).
- Begin every new file with the standard copyright and author header using `copyright-name` from [`.tinytau/config.yml`](/.tinytau/config.yml).
- Begin substantive files with a `/-! ... -/` module docstring describing the mathematics covered and its purpose; keep formalization design notes (`## Design notes`) here rather than in `Blueprint/*AI.lean`.
- Document public definitions, main theorems, non-obvious abbreviations, and exported instances whose purpose is unclear.

```lean
/-
Copyright (c) 2026 <copyright-name>. All rights reserved.
Released under Apache 2.0 license as described in the file LICENSE.
Authors: <copyright-name>
-/
module

import Mathlib.Data.Int.Basic

/-!
# Basic Arithmetic

Parity definitions and basic closure properties on `ℤ`.
-/

namespace Library

/-- An integer is even if it is twice another integer. -/
public def IsEven (n : ℤ) : Prop :=
  ∃ k : ℤ, n = 2 * k

/-- The sum of two even integers is even. -/
public theorem isEven_add {a b : ℤ} (ha : IsEven a) (hb : IsEven b) : IsEven (a + b) := by
  rcases ha with ⟨k, rfl⟩
  rcases hb with ⟨l, rfl⟩
  exact ⟨k + l, by ring⟩

end Library
```

## Authoring `*AI.lean` Modules

- **Scope & Syntax**: `*AI.lean` modules contain only Blueprint bindings and optional Verso prose—never Lean definitions, theorems, or proofs (those belong in `<ProjectName>/`), and do not use `module`. See [`pandoc-verso`](https://github.com/sun123zxy/pandoc-verso/blob/main/docs/spec.md) for Verso/Blueprint markup and `blueprint_attach` syntax.
- **Alignment Preamble (before `#doc`)**: Place `blueprint_attach` bindings, `Sync`/`Bump` `TODO:` leftover comments, and any brief working notes aligning Blueprint anchors with the Lean library **before** `#doc (Manual)`. Rely on project-wide `verso.blueprint.autoDeps` to infer `uses` / `proofUses` from attached Lean declarations; supply explicit `uses := [...]` or `proofUses := [...]` for unformalized nodes or informal dependencies not yet reflected in Lean. A binding-only `*AI.lean` ends here and is only `import`ed (not `{include}`d) in `Blueprint.lean`.
- **Supplementary Prose (`#doc (Manual)`, optional)**:
  - **Style**: Write `#doc` prose as **pure-math, human-readable exposition**—do not spill Lean or formalization implementation details into the text (keep formalization design notes in `<ProjectName>/` docstrings).
  - **Content**: Provide formalization-oriented mathematical supplements to the human text: side notes, filled-in proof details or missing informal proofs, missing formalization anchors (e.g. unnumbered examples or claims), prerequisite or stepping-stone theory needed to bridge to formalization, and explicit **`# Errata`** sections (see below).
  - **Errata for Human Manuscript Errors**: When formalization uncovers a substantive error in the read-only human text (e.g. a false claim, missing hypothesis, wrong sign, or flawed proof step) and no upstream PR is opened (such as when `gh.human-pr` is `false`), do **not** hide the discrepancy in a Lean `--` comment. Record it in an explicit `# Errata` section inside `#doc (Manual)` in the relevant `*AI.lean` module—citing the affected human node or section, stating the error, and giving the corrected mathematics—and `{include}` that module in `Blueprint.lean` so the erratum is visible on the rendered Blueprint site. Prune resolved errata once `Sync` imports the upstream fix.
  - **Title Suffix & Inclusion**: Every `#doc (Manual)` title in a `*AI.lean` module must end with `" (AI)"` (`<Original Document Title> (AI)` for a companion to a human document, or `<Descriptive Title> (AI)` for a standalone note), and the module must be both `import`ed and `{include}`d in `Blueprint.lean`.

```lean
-- Blueprint/ArithmeticAI.lean
import VersoManual
import VersoBlueprint
import PandocVerso
import Library.Arithmetic

-- Alignment preamble: bindings and sync/working notes go before `#doc`.
blueprint_attach "def-even" (lean := Library.IsEven)
blueprint_attach "thm-even-add" (lean := Library.isEven_add)
blueprint_attach "lem-even-double" (lean := Library.isEven_two_mul)

-- Override dependencies or attach multiple declarations to one node:
-- blueprint_attach "thm-main" (lean := [Library.main_a, Library.main_b])
--   (uses := ["def-even"]) (proofUses := ["lem-even-double"]) (autoDeps := false)

-- Optional `#doc` block (omit for binding-only `*AI.lean` files):
open Verso.Genre Verso.Genre.Manual Informal

#doc (Manual) "Basic Arithmetic (AI)" =>

The following auxiliary lemma supplies an intermediate step used in
{bpref "thm-even-add"}[the closure theorem].

:::lemma_ "lem-even-double"
For every integer $`k`, the integer $`2k` is even.
:::

:::proof "lem-even-double"
Immediate from the definition of parity.
:::
```

## Root Blueprint Index

`Blueprint.lean` must `import` all human-generated chapters and `*AI.lean` modules (so every `blueprint_attach` binding is registered in the environment), render `{blueprint_graph}` and `{blueprint_summary}`, and `{include}` the human chapters plus every document-bearing `*AI.lean` module in reading order (do not `{include}` binding-only `*AI.lean` files):

```lean
import Verso
import VersoManual
import VersoBlueprint
import VersoBlueprint.Commands.Graph
import VersoBlueprint.Commands.Summary
import Library
import Blueprint.Arithmetic        -- human-generated chapter
import Blueprint.ArithmeticAI      -- registers `blueprint_attach` bindings

open Verso.Genre Verso.Genre.Manual Informal

#doc (Manual) "Library Blueprint" =>

{blueprint_graph}
{blueprint_summary}

{include 0 Blueprint.Arithmetic}
{include 0 Blueprint.ArithmeticAI}
```
