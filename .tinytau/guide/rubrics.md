---
name: Formalization Quality Rubrics
description: Quality standards for Lean 4 formalizations and Blueprint updates.
---

Use these rubrics for pre-commit self-checks and supervisor audits ([`supervisor/review.md`](/.tinytau/prompt/supervisor/review.md)). Passing [`guide/check.md`](/.tinytau/guide/check.md) verifies kernel soundness, not mathematical faithfulness or library quality.

## Integrity Rubrics (Blocking)

### Correctness and Faithfulness (`correctness`)

Inspect every definition and theorem adversarially for counterexamples, vacuous cases, or hidden narrowing.

- **No Mis-formalization**: Match `Blueprint/` faithfully—check quantifiers, implication directions, edge cases (empty, zero, degenerate, characteristic `p`), and underlying objects.
- **No Weakened Claims**: Do not over-strengthen hypotheses, smuggle theorems into structure fields, or weaken non-existence to `Nat.card α = 0` (which also holds when `α` is infinite; use `IsEmpty α` or `¬ P`).
- **No Vacuity, Tautology, or Placeholders**: Avoid trivial statements, definitions defeq to `True` or their own restatement, and unexercised `Prop`-valued definitions/classes lacking a consumer or nontrivial witness.
- **No Faked Prerequisites**: Formalize missing prerequisites rather than assuming or bundling them; if adding a narrower stepping-stone lemma in `*AI.lean`, leave the main target unattached.
- **Permitted `sorry` Scope**: `sorry` is allowed *only* on genuinely non-trivial proofs when formalizing statements ahead of their proofs or factoring out explicit sub-lemmas as separate blueprint targets—never on trivial corollaries or left behind on a target whose proof you are completing. Prefer keeping definitions, `Defs.lean`, and `Basic.lean` (core API lemmas and nontrivial sanity witnesses) sorry-free.

### Blueprint Integrity (`blueprint`)

- **Ownership & Format**: Follow [`schema/docs.md`](/.tinytau/schema/docs.md) and [`schema/pandoc.md`](/.tinytau/schema/pandoc.md) (human files read-only outside `Sync`; `#doc (Manual)` titles in `*AI.lean` carry the `" (AI)"` suffix).
- **No Unanchored Theory**: Every `*AI.lean` file and AI-added node must cite the human target(s) or concrete formalization gap it serves, with mathematically sound prose consistent with Lean.
- **Complete Attachments**: Every `blueprint_attach` must cover all claims in `"label"` (attaching multiple declarations when needed).

### Reuse and Duplication (`reuse`)

- **Upstream-First Definitions**: Build on canonical Mathlib and Tau Ceti definitions, structures, and typeclasses instead of rolling parallel custom types that cut off access to upstream lemmas and automation; only introduce a new definition when no upstream object captures the mathematics cleanly (and bridge back to upstream types where possible).
- **Direct Replacements**: Search Mathlib, Tau Ceti, and local modules before introducing declarations that duplicate existing mathematics (up to renaming, unfolding, symmetry/duality, or trivial bridging).
- **Proof Plumbing & Combinators**: Prefer existing combinators and named lemmas over manually re-proving routine steps.
- **No In-Repo Duplication**: Avoid duplicate local helpers across files, `private` restatements of public lemmas up to defeq, composite lemmas already closed by `@[simp]`, and compatibility-only aliases or shims.

### Scope (`scope`)

- **Blueprint Fit**: New mathematics (`Feat`) must advance a specific `Blueprint/` target or a proximate prerequisite; avoid speculative theory detached from the blueprint. Resolving `Sync`/`Bump` leftovers (`Resolve`) and supervisor-directed code improvements (`refactor`) are always in scope.
- **Single Topic**: Keep each commit to one coherent topic (`Fix`, `Sync`, `Bump`, `Resolve`, `Feat`, or supervisor-directed `refactor`); do not mix unrelated targets or opportunistic refactors into feature work. Updating `*AI.lean` / `Blueprint.lean` alongside the Lean code for the same target is one unit. Reserve `TODO:` comments in `Blueprint/` and `<ProjectName>/` for concrete `Sync`/`Bump` leftovers consumed by `Resolve`.

### Attribution (`attribution`)

- **Credit Sources**: Credit vendored/adapted formalizations (Mathlib, Tau Ceti, external repos) and informal sources (papers, textbooks, blueprints, Zulip) whose theorem order, notation, or proof structure is followed. Do not add artificial citations for routine self-contained work.

---

## Engineering & Style Rubrics

### Public API & Automation Surface (`api-design`)

- **Definitions & Visibility**: Weigh `def` (abstraction barrier), `abbrev` (transparent alias inheriting instances), and `structure` (named fields and extensionality) based on whether downstream code should see through the definition. Write data-valued definitions and instances in term mode rather than using `rw`-like tactics, which produce poor definitional equality. Keep general infrastructure `public` in its canonical module and proof-internal helpers `private`, and weigh `@[expose]` carefully (avoid exposing unless consumers must unfold or compute with the definition).
- **Typeclasses vs. Structures**: Weigh `class` against explicit `structure` (see [Baanen 2022](https://arxiv.org/abs/2202.01629) and [Mathlib Library Notes](https://leanprover-community.github.io/mathlib4_docs/notes.html)):
  - Use `class` for canonical, synthesizable structure (hierarchies, `Prop`-valued mixins, or `FunLike`/`SetLike`-style interface classes over bundled structures), and explicit `structure` (or non-instance `def`) for bundled objects/morphisms or when multiple non-defeq structures can coexist on the same type.
  - Prefer bundled `extends` inheritance to avoid exponential term-size blowup, except when the superclass has fewer parameters than the subclass (which creates dangerous instances with free metavariables—use an instance parameter or `outParam` instead).
  - Ensure overlapping instances agree definitionally (forgetful inheritance, type tags, `Prop`-valued classes when data is unneeded, and `abbrev`/`@[reducible]` on instance-building helpers), and annotate extra input universes with `@[univ_out_params]`.
  - Keep typeclass search fast and clean: order instance arguments left-to-right so fast-failing constraints come first, lower priority on blanket or slow-failing instances, use implicit `{}` rather than `[]` when an instance is already determined or non-canonical, avoid global `Fact` instances, and do not add proof-only `[Decidable ...]` assumptions to classical statements (use `classical` in proofs instead).
- **Extensionality**: Avoid unconstrained free data in bundled structures; annotate core structures with `@[ext]` / `@[grind ext]` where appropriate, preferring partially-applied `ext` lemmas (e.g. `f.comp of = g.comp of → f = g`) when chaining extensionality helps.
- **Automation Annotations (`simp` / `grind`)**: Design lemma sets deliberately for proof automation, respecting the difference between `simp` (normal-form rewriting) and `grind` (congruence closure and case splitting) per the [Lean `grind` annotation guideline](https://lean-lang.org/doc/reference/latest/The--grind--tactic/Annotating-Libraries-for--grind/): annotate clean interface lemmas rather than raw unfoldings that bloat or degrade automation, avoid overlapping redundant annotations, and avoid global `@[simp]` lemmas with weak discrimination-tree keys that trigger failing typeclass searches across unrelated terms (use `scoped simp` or adjusted priority instead). Leave mathematically significant theorems unannotated so proofs cite them explicitly, and do not attach global annotations to Mathlib definitions.
- **Elaboration-Friendly Statements**: Formulate property/composition lemmas so Lean's left-to-right elaborator infers functions cleanly (e.g. generalize point arguments over an arbitrary domain `X` for dot notation, and provide `comp_of_eq`-style `P g y → P f x → f x = y → P (g ∘ f) x` variants where needed).

### Generality (`generality`)

- **No Unused Hypotheses**: Drop assumptions that are unused, implied by other hypotheses, or contradicted by a nearby more general theorem.
- **General-First Factoring**: Prove the general statement first and derive special cases rather than duplicating proofs, while avoiding speculative over-abstraction.

### Placement, Layering, and Imports (`placement`)

- **`ForTauCeti/` vs. Paper-Specific Code**: Place general, upstreamable mathematical infrastructure (definitions, instances, and theorems suitable for Mathlib or Tau Ceti) under `<ProjectName>/ForTauCeti/`, stated in natural upstream-ready generality and Mathlib-compatible namespaces with no paper-specific assumptions or notation. Build paper-specific constructions, case splits, and blueprint targets separately outside `ForTauCeti/`.
- **Canonical Home**: Place each declaration in the module matching its topic and dependency level (never hide a misplaced declaration with `private`). When relocating, update all imports and delete the old module in the same commit.
- **`Defs` / `Basic` / Topic Layering**: For non-trivial topics, separate lightweight definitions/instances (`Defs.lean`), core API lemmas (`Basic.lean`), and focused topic files (`Canonical.lean`, `Split.lean`, …). Group sibling files sharing a subject prefix (`Foo.lean` + `FooBar.lean`) under a `Foo/` directory.
- **Minimal, Grouped `module` Imports**: Follow Mathlib layout (`module`, blank line, `public import`s, blank line, private `import`s; `meta` imports first within each group). Remove unused imports and avoid broad `import Mathlib` / `import Mathlib.Tactic`.

### Naming and Notation (`naming`)

Follow [Mathlib naming conventions](https://mathlib.org/contribute/naming.html):

- **Casing & Spelling**: American English in declaration names; `UpperCamelCase` for files, `Type`s, `Prop`s, structures, classes, and inductives; `lowerCamelCase` for values and `Type`-valued functions; `snake_case` for theorems/proofs.
- **Accuracy & Dot Notation**: Name lemmas after their conclusion (never overclaiming, e.g. `_iff` for one-way or `_eq` for `≤`). Place declarations taking an existing type first in that type's namespace for dot notation. Keep notation minimal and `scoped`.

### Documentation (`documentation`)

Follow [`schema/docs.md`](/.tinytau/schema/docs.md) for required headers and docstrings:

- **Mathematical "Why" & `## Design notes`**: Keep module docstrings mathematical (not PR-process or coordination narrative). In core foundational modules (`Defs.lean`, `Basic.lean`), include a brief `## Design notes` recording non-obvious representation choices and library-wide automation conventions so later commits stay consistent.
- **Honesty**: Describe the mathematical object or result, not the proof script, and never overclaim beyond the Lean statement.

### Proof Quality (`proof-quality`)

- **Automation First**: Prefer `grind`, `simp`, `omega`, `ring`, `abel`, `linarith` over brittle chains of named-lemma rewrites. If a mathematically routine lemma is unexpectedly hard to prove, treat it as a signal to fix the API or automation annotations rather than working around it.
- **No Undocumented Defeq Hacks**: Avoid `change` / `show` without a comment explaining why; prefer explicit lemmas or `convert`, and avoid unfolding-heavy `simpa`.
- **Factoring**: Extract substantial or repeated reasoning into helpers; split long proofs (> ~30–50 lines) into preliminary lemmas or add brief structural comments.

### Lean / Mathlib Code Style (`style`)

Follow [Mathlib style guidelines](https://mathlib.org/contribute/style.html):

- **Line Length**: Keep lines within 100 characters.
- **`lemma` vs. `theorem`**: Reserve `theorem` for results of genuine mathematical significance; use `lemma` for auxiliary results.
- **Statement Shape**: Put hypotheses left of `:` when immediately introduced (pattern-matching excepted). Prefer separate hypotheses `(hP : P) (hQ : Q)` over `(hPQ : P ∧ Q)`, and separate lemmas over `Q ∧ R` return types (a `private` conjunction helper is fine to avoid duplicating a proof).
- **Syntax & Layout**: Space after binders; use `fun x ↦ ...` (never `λ`) and `(· + 1)` for simple lambdas; align `calc` relations and use `·` bullets for multi-goal branches.
- **No Guard Bypasses**: Do not add `set_option maxHeartbeats`, `set_option hygiene false`, or disable linters without a documented, exceptional justification.
