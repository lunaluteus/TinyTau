---
name: Formalization Quality Rubrics
description: Reference quality standards for self-checking Lean 4 formalizations before committing.
---

Use these rubrics before committing formalization changes.

## Correctness and Faithfulness (`correctness`)

Every new definition and theorem must faithfully capture the intended mathematics. Alongside compilation, inspect the statement against the mathematical source. Inspect every definition and statement adversarially: try to find a counterexample, vacuous case, or hidden narrowing.

- **No Mis-formalization**: Verify that the Lean statement matches the Blueprint statement. Check quantifiers, implication directions, edge cases (empty, zero, degenerate, characteristic `p`), and underlying objects.
- **No Weakened Claims / Content in Hypotheses**: Do not make hypotheses too strong or smuggle real mathematical content into assumptions (e.g., a structure turning downstream theorems into fields rather than consequences).
- **No Vacuity or Tautology**: Avoid statements that hold trivially, definitions defeq to `True` or to their own restatement, or definitions that shift difficulty elsewhere instead of discharging it.
- **No Placeholders**: Never use `True` or any trivial stand-in in a signature or structure field.
- **No Unexercised Predicates**: Every new `Prop`-valued definition, class, or hypothesis structure should have a consuming theorem or a nontrivial witness.
- **No Over-Strong Assumptions**: Do not add typeclass or structural assumptions that narrow the claim beyond the roadmap target—unless explicitly documented as a stepping-stone lemma in the companion while keeping the main target open.
- **No Faked Prerequisites**: If a target needs a missing prerequisite, formalize the real prerequisite first rather than assuming it, bundling it as a hypothesis, or substituting a weaker stand-in.

## Reuse and Duplication (`reuse`)

Reuse existing declarations from the local project and its dependencies instead of reinventing or wrapping them unnecessarily.

- **Direct Replacements**: Search local modules and their dependencies before introducing a new declaration that duplicates existing mathematical content (up to renaming, definitional unfolding, symmetry/duality, or trivial bridging).
- **Proof Plumbing**: In multi-line proofs, check whether standard steps (image/preimage, `Finsupp`, `Fin` case splits, etc.) already have named lemmas.
- **Library Combinators**: Prefer existing library combinators over manually assembled definitions.
- **No In-Repo Duplication**: Avoid `private` lemmas restating public ones up to defeq, composite lemmas already closed by `@[simp]`, and `∧`-bundles of existing lemmas. (Per-type restatements or specializations of generic lemmas are acceptable when they have genuine consumers.)
- **No Compatibility Shims**: Do not keep compatibility-only aliases, wrapper declarations, forwarding modules, or deprecated shims.

## Scope: Roadmap Fit and Single Topic (`scope`)

Keep each commit focused on a single coherent topic that belongs in the repository.

- Keep each change focused on one Blueprint statement or a concrete prerequisite.
- Document why a dependency is needed and check that it is still used.
- Follow the [Blueprint source rules](../schema/roadmap.md) for file ownership and proof links.
- Credit copied or closely adapted formalizations and substantial mathematical sources.

## Attribution (`attribution`)

Credit external formal and informal sources relied upon.

- **Formal Sources**: Credit vendored Mathlib or Tau Ceti material, copied or closely adapted formalizations, and central declarations a construction follows (routine Mathlib imports do not need special attribution).
- **Informal Sources**: Credit papers, textbooks, blueprints, lecture notes, or Zulip discussions followed.
- **No Source Laundering**: If the theorem order, notation, or proof structure closely mirrors an identifiable source, credit it even if no text was copied verbatim. Do not add artificial citations for routine, self-contained work.

## Public API (`api-design`)

Keep the public interface clean, extensional, and practical for downstream use within this repository.

- **Appropriate Visibility**: General, standalone infrastructure should be public in its canonical module rather than hidden as `private`; genuine proof-internal helpers should stay `private`. Avoid `@[expose]` unless consumers need to unfold or compute with the definition.
- **Usable Characteristic API**: Provide enough basic lemmas (introduction/elimination, `@[simp]`/`@[grind]` where helpful) so downstream code does not have to unfold definitions. Do not over-engineer exhaustive Mathlib-style API coverage if project consumers do not need it.
- **Extensionality**: Bundled definitions must not carry unconstrained free data that breaks `@[ext]` or equality reasoning.

## Generality (`generality`)

Write statements at a practical level of generality for reuse within this repository.

- **No Unused Hypotheses**: Remove assumptions that are unused or contradicted by a more general nearby theorem.
- **General-First Factoring**: Prove the general statement first and derive special cases from it, rather than duplicating proofs across special cases.
- **Balanced Abstraction**: Avoid both speculative over-abstraction (parameters with no consumer or roadmap need) and premature Mathlib-level over-generalization that stalls research progress.

## Placement and Imports (`placement`)

Place declarations in canonical modules and keep imports clean.

- **Canonical Module Home**: Place each declaration in the Lean file whose topic, abstraction level, and dependencies match it. Do not put roadmap-specific declarations in generic files, and do not hide misplaced declarations with `private`.
- **Clean Relocations**: Moving a declaration or module must update all in-repo imports in the same commit (no forwarding modules or `deprecated_module` shims).
- **Minimal Imports**: Remove unused imports and avoid broad `import Mathlib` where specific module imports suffice.

## Naming and Notation (`naming`)

Keep names and notation clear, accurate, and consistent with Lean/Mathlib conventions.

- **Clarity & Consistency**: Names should match adjacent project declarations and describe the **conclusion**, not the proof method.
- **No Overclaiming**: A name must not promise more than the statement proves (e.g., `…_iff` for a one-way implication, or `…_eq` for `≤`).
- **Dot Notation**: Declarations whose first explicit argument is an existing Lean or Mathlib type should live in that type's namespace so `x.foo` resolves cleanly.
- **Notation**: Introduce notation sparingly, make it `scoped`, and follow Mathlib precedent and precedence.

## Documentation (`documentation`)

Write accurate, concise docstrings and comments in Lean files and follow [`schema/docs.md`](/.tinytau/schema/docs.md). Describe the mathematical object or statement. Keep docstrings up to date and avoid overclaiming.

## Proof Quality (`proof-quality`)

Keep proofs maintainable and readable.

- **Automation First**: Prefer robust automation (`grind`, `simp`, `omega`) over brittle chains of named-lemma rewrites.
- **Explicit Defeq Manipulation**: Avoid `change` or `show` without a comment explaining why the goal cannot be closed directly; prefer explicit lemmas over accidental definitional equality across wrappers or coercions.
- **Avoid Fragile `simpa`**: Watch for `simpa` calls that close non-obvious goals via heavy unfolding.
- **Structure & Factoring**: Extract substantial or repeated reasoning into reusable helper lemmas while keeping genuine one-offs inline. Split long proofs (> ~50 lines) into preliminary lemmas or include brief structural comments.
