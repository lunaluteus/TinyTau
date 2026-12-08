---
name: Documentation and Blueprint Organization Schema
description: Contract and annotated examples for organizing Library/, Blueprint/, *AI.lean bindings, and Blueprint.lean.
---

## Layout and Ownership

- **Human-generated files (strictly read-only for AI)**: every file under `Blueprint/` except `.lean` files whose stem ends with `AI` (synced mechanically per [`schema/pandoc.md`](/.tinytau/schema/pandoc.md)).
- **AI-maintained blueprint files**: any `.lean` modules under `Blueprint/` whose stem ends with `AI` (at any depth), plus the root `Blueprint.lean`. Organize them freely as needed—there is no required directory mirror or fixed naming hierarchy beyond the `*AI.lean` suffix.
- **AI-maintained Lean library**: `<ProjectName>/` and `<ProjectName>.lean`, organized freely into modules and subdirectories as fits the mathematics.

Illustrative minimal layout:

```text
<ProjectName>/
  Arithmetic.lean       # Pure Lean 4 `module` (no VersoBlueprint / Blueprint imports)
Blueprint/
  Arithmetic.lean       # Synced from upstream AST (read-only for AI)
  ArithmeticAI.lean     # `blueprint_attach` bindings + optional supplementary Verso notes
Blueprint.lean          # Root VersoBlueprint index
```

## Lean Library Documentation

- Keep `<ProjectName>/` pure Lean 4: use `module`, write normal `/-- ... -/` docstrings, and **never** import `VersoBlueprint`, `PandocVerso`, or `Blueprint.*`.
- Begin every new file with the standard copyright and author header using `copyright-name` from [`.tinytau/config.yml`](/.tinytau/config.yml).
- Begin substantive files with a `/-! ... -/` module docstring describing the mathematics covered and its purpose.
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

## Connecting Declarations to the Blueprint

- Attach Lean declarations and dependency edges to Blueprint labels from `*AI.lean` modules under `Blueprint/` via `blueprint_attach` (`import PandocVerso`).
- Rely on project-wide `verso.blueprint.autoDeps` to infer `uses` / `proofUses` from attached Lean declarations; supply explicit `uses := [...]` or `proofUses := [...]` for unformalized nodes or informal dependencies not yet reflected in Lean.
- When the human exposition needs intermediate stepping-stone lemmas (`:::lemma_ "lem-aux"`) or a missing informal proof (`:::proof "thm-main"`), add them in a `#doc (Manual)` block inside any `*AI.lean` module under `Blueprint/` (organized however best fits the project) and `{include}` that module in `Blueprint.lean`.
- **AI Document Title Suffix**: Every `#doc (Manual)` title in a `*AI.lean` module must end with `" (AI)"` so human readers can immediately distinguish AI-generated pages from human-authored documents on the rendered Blueprint site:
  - For a companion to a specific human document, use `<Original Document Title> (AI)`.
  - For standalone/free-form AI documents, use `<Descriptive Title> (AI)`.

```lean
-- Blueprint/ArithmeticAI.lean
import VersoBlueprint
import PandocVerso
import Library.Arithmetic

-- Formalized declarations (`autoDeps` infers uses/proofUses from Lean)
blueprint_attach "def-even" (lean := Library.IsEven)
blueprint_attach "thm-even-add" (lean := Library.isEven_add)

-- Override dependencies or attach multiple declarations to one node:
-- blueprint_attach "thm-main" (lean := [Library.main_a, Library.main_b])
--   (uses := ["def-even"]) (proofUses := ["lem-aux"]) (autoDeps := false)

-- Informal dependency edges for an unformalized node:
-- blueprint_attach "thm-future" (uses := ["thm-even-add"])
```

## Root Blueprint Index

`Blueprint.lean` must import all human-generated chapters and `*AI.lean` modules (so every `blueprint_attach` binding is registered in the environment), render `{blueprint_graph}` and `{blueprint_summary}`, and `{include}` the chapters in reading order:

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
```
